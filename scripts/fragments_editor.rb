#!/usr/bin/env ruby

require "json"
require "open3"
require "webrick"
require "yaml"

ROOT = File.expand_path("..", __dir__)
DATA_FILE = File.join(ROOT, "_data", "fragments.yml")
ORIGINALS_DIR = File.join(ROOT, "images", "fragments", "originals")
BASE_URL = "http://127.0.0.1:9292"

EDITOR_HTML = <<~'HTML'
  <!doctype html>
  <html lang="fr">
    <head>
      <meta charset="utf-8">
      <meta name="viewport" content="width=device-width, initial-scale=1">
      <title>Organiser FRAGMENTS</title>
      <style>
        :root { color-scheme: dark; font-family: Arial, sans-serif; }
        body { margin: 0; padding: 2rem 15px; color: #f2efe4; background: #11130f; }
        header { max-width: 900px; margin: 0 auto 2rem; }
        h1 { margin: 0 0 .5rem; color: #f3bb52; }
        p { line-height: 1.5; }
        button { margin: .25rem .5rem .25rem 0; padding: .65rem 1rem; border: 1px solid #777; border-radius: 4px; color: #fff; background: #292d26; cursor: pointer; }
        button:hover, button:focus-visible { border-color: #f3bb52; }
        #status { display: inline-block; }
        #gallery { max-width: 1120px; margin: 0 auto; padding: 0; columns: 3 18rem; column-gap: 1rem; list-style: none; }
        #gallery li { break-inside: avoid; margin-bottom: 1rem; cursor: grab; user-select: none; touch-action: none; }
        #gallery li:active { cursor: grabbing; }
        #gallery li.dragging { opacity: .4; }
        #gallery li.drop-target { outline: 2px solid #f3bb52; outline-offset: 2px; }
        #gallery img { display: block; width: 100%; height: auto; border-radius: 8px; }
      </style>
    </head>
    <body>
      <header>
        <h1>Organiser FRAGMENTS</h1>
        <p>Faites glisser les photos pour changer leur ordre. Le bouton Enregistrer applique l’ordre à la galerie et reconstruit le site.</p>
        <button id="save" type="button">Enregistrer l’ordre</button>
        <button id="reload" type="button">Recharger l’ordre enregistré</button>
        <span id="status" role="status" aria-live="polite"></span>
      </header>
      <ul id="gallery" aria-label="Photos à réorganiser"></ul>
      <script>
        const gallery = document.querySelector("#gallery");
        const status = document.querySelector("#status");
        let draggedItem = null;
        let dropTarget = null;
        let insertBeforeTarget = false;
        let dragPointerId = null;
        let startX = 0;
        let startY = 0;
        let isDragging = false;

        async function loadPhotos() {
          status.textContent = "Chargement…";
          const response = await fetch("/api/photos", { cache: "no-store" });
          if (!response.ok) throw new Error("Impossible de charger la galerie.");
          const { photos } = await response.json();
          gallery.replaceChildren();
          for (const photo of photos) {
            const item = document.createElement("li");
            item.dataset.file = photo.file;
            item.title = photo.file;

            const image = document.createElement("img");
            image.src = `/photo?file=${encodeURIComponent(photo.file)}`;
            image.alt = photo.alt;
            image.draggable = false;
            item.append(image);
            gallery.append(item);
          }
          status.textContent = `${photos.length} photos chargées.`;
        }

        gallery.addEventListener("pointerdown", (event) => {
          if (event.button !== 0) return;
          draggedItem = event.target.closest("li");
          if (!draggedItem) return;
          event.preventDefault();
          dragPointerId = event.pointerId;
          startX = event.clientX;
          startY = event.clientY;
          draggedItem.setPointerCapture(event.pointerId);
        });

        function updateDropTarget(event) {
          const target = document.elementFromPoint(event.clientX, event.clientY)?.closest("li");
          if (!draggedItem) return;
          if (!target || target === draggedItem) {
            if (dropTarget) dropTarget.classList.remove("drop-target");
            dropTarget = null;
            return;
          }

          if (dropTarget && dropTarget !== target) dropTarget.classList.remove("drop-target");
          dropTarget = target;
          dropTarget.classList.add("drop-target");
          const bounds = target.getBoundingClientRect();
          insertBeforeTarget = event.clientY < bounds.top + bounds.height / 2;
        }

        gallery.addEventListener("pointermove", (event) => {
          if (!draggedItem || event.pointerId !== dragPointerId) return;
          if (!isDragging && Math.hypot(event.clientX - startX, event.clientY - startY) < 6) return;
          isDragging = true;
          draggedItem.classList.add("dragging");
          event.preventDefault();
          updateDropTarget(event);
        });

        function finishDrag(event) {
          if (!draggedItem || (event && event.pointerId !== dragPointerId)) return;
          if (isDragging) {
            updateDropTarget(event);
            if (dropTarget && dropTarget !== draggedItem) {
              gallery.insertBefore(draggedItem, insertBeforeTarget ? dropTarget : dropTarget.nextElementSibling);
            }
          }
          if (draggedItem) draggedItem.classList.remove("dragging");
          if (dropTarget) dropTarget.classList.remove("drop-target");
          draggedItem = null;
          dropTarget = null;
          dragPointerId = null;
          isDragging = false;
        }

        gallery.addEventListener("pointerup", finishDrag);
        gallery.addEventListener("pointercancel", finishDrag);

        document.querySelector("#save").addEventListener("click", async (event) => {
          const button = event.currentTarget;
          button.disabled = true;
          status.textContent = "Enregistrement et reconstruction…";
          try {
            const order = Array.from(gallery.children, (item) => item.dataset.file);
            const response = await fetch("/api/order", {
              method: "POST",
              headers: { "Content-Type": "application/json" },
              body: JSON.stringify({ order })
            });
            const result = await response.json();
            if (!response.ok) throw new Error(result.error || "Échec de l’enregistrement.");
            status.textContent = result.message;
          } catch (error) {
            status.textContent = error.message;
          } finally {
            button.disabled = false;
          }
        });

        document.querySelector("#reload").addEventListener("click", () => {
          loadPhotos().catch((error) => { status.textContent = error.message; });
        });

        loadPhotos().catch((error) => { status.textContent = error.message; });
      </script>
    </body>
  </html>
HTML

def load_records(source = File.read(DATA_FILE, encoding: "UTF-8"))
  records = YAML.safe_load(source, permitted_classes: [], permitted_symbols: [], aliases: false)
  unless records.is_a?(Array) && records.all? { |record| record.is_a?(Hash) && record["file"].is_a?(String) && record["alt"].is_a?(String) }
    raise ArgumentError, "Le fichier fragments.yml n’a pas le format attendu."
  end

  records
end

def reorder_data!(order)
  source = File.read(DATA_FILE, encoding: "UTF-8")
  records = load_records(source)
  files = records.map { |record| record.fetch("file") }

  unless order.is_a?(Array) && order.all? { |file| file.is_a?(String) } &&
      order.length == files.length && order.uniq.length == files.length && order.sort == files.sort
    raise ArgumentError, "La liste reçue ne correspond pas exactement aux photos de la galerie."
  end

  blocks = source.lines.slice_before(/^- file: /).map(&:join).reject { |block| block.strip.empty? }
  blocks_by_file = blocks.to_h do |block|
    record = YAML.safe_load(block, permitted_classes: [], permitted_symbols: [], aliases: false).first
    [record.fetch("file"), block]
  end
  unless blocks_by_file.keys.sort == files.sort
    raise ArgumentError, "Impossible de préserver le format de fragments.yml."
  end

  temporary_file = "#{DATA_FILE}.tmp"
  File.binwrite(temporary_file, order.map { |file| blocks_by_file.fetch(file) }.join)
  File.chmod(File.stat(DATA_FILE).mode & 0o777, temporary_file)
  File.rename(temporary_file, DATA_FILE)
ensure
  File.delete(temporary_file) if defined?(temporary_file) && File.exist?(temporary_file)
end

def send_json(response, status, value)
  response.status = status
  response["Content-Type"] = "application/json; charset=utf-8"
  response["Cache-Control"] = "no-store"
  response["X-Content-Type-Options"] = "nosniff"
  response.body = JSON.generate(value)
end

server = WEBrick::HTTPServer.new(
  BindAddress: "127.0.0.1",
  Port: 9292,
  Logger: WEBrick::Log.new($stderr, WEBrick::Log::WARN),
  AccessLog: []
)

server.mount_proc("/") do |request, response|
  begin
    if request.request_method == "GET" && request.path == "/"
      response["Content-Type"] = "text/html; charset=utf-8"
      response["Cache-Control"] = "no-store"
      response.body = EDITOR_HTML
    elsif request.request_method == "GET" && request.path == "/api/photos"
      send_json(response, 200, photos: load_records)
    elsif request.request_method == "GET" && request.path == "/photo"
      filename = request.query["file"]
      record = load_records.find { |photo| photo["file"] == filename }
      image_path = File.join(ORIGINALS_DIR, filename.to_s)
      if record && File.basename(filename) == filename && File.file?(image_path)
        response["Content-Type"] = "image/jpeg"
        response["Cache-Control"] = "no-store"
        response["X-Content-Type-Options"] = "nosniff"
        response.body = File.binread(image_path)
      else
        response.status = 404
        response.body = "Photo introuvable."
      end
    elsif request.request_method == "POST" && request.path == "/api/order"
      unless request["origin"] == BASE_URL && request["content-type"].to_s.start_with?("application/json")
        response.status = 403
        response.body = "Requête refusée."
        next
      end

      payload = JSON.parse(request.body.to_s)
      reorder_data!(payload["order"])
      output, error_output, status = Open3.capture3("bundle", "exec", "jekyll", "build", chdir: ROOT)
      if status.success?
        send_json(response, 200, message: "Ordre enregistré et site reconstruit.")
      else
        warn error_output
        send_json(response, 500, error: "Ordre enregistré, mais la reconstruction Jekyll a échoué.")
      end
    else
      response.status = 404
      response.body = "Route introuvable."
    end
  rescue JSON::ParserError, ArgumentError => error
    send_json(response, 400, error: error.message)
  rescue StandardError => error
    warn "#{error.class}: #{error.message}"
    send_json(response, 500, error: "Erreur locale : #{error.message}")
  end
end

trap("INT") { server.shutdown }
puts "Éditeur FRAGMENTS : #{BASE_URL}"
puts "Arrêt : Ctrl+C"
server.start
