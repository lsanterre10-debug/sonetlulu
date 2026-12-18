document.querySelectorAll(".site-nav .nav-toggle").forEach((button) => {
  const navigation = document.getElementById(button.getAttribute("aria-controls"));
  const nav = button.closest(".site-nav");
  if (!navigation || !nav) return;

  nav.classList.add("has-toggle");
  button.addEventListener("click", () => {
    const expanded = button.getAttribute("aria-expanded") === "true";
    button.setAttribute("aria-expanded", String(!expanded));
    nav.classList.toggle("is-open", !expanded);
  });

  nav.addEventListener("keydown", (event) => {
    if (event.key !== "Escape") return;
    nav.classList.remove("is-open");
    button.setAttribute("aria-expanded", "false");
    button.focus();
  });
});
