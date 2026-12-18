document.querySelectorAll(".media-video-poster").forEach((button) => {
  button.addEventListener("click", () => {
    const videoUrl = new URL(button.dataset.videoUrl);
    videoUrl.searchParams.set("autoplay", "1");
    videoUrl.searchParams.set("playsinline", "1");

    const iframe = document.createElement("iframe");
    iframe.src = videoUrl.toString();
    iframe.title = button.dataset.videoTitle;
    iframe.allow = "accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share";
    iframe.referrerPolicy = "strict-origin-when-cross-origin";
    iframe.allowFullscreen = true;

    button.replaceWith(iframe);
  });
});
