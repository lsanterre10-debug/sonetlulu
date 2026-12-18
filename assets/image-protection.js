const isImageTarget = (target) => target instanceof Element && target.closest("img");

document.addEventListener("contextmenu", (event) => {
  if (isImageTarget(event.target)) {
    event.preventDefault();
  }
});

document.addEventListener("dragstart", (event) => {
  if (isImageTarget(event.target)) {
    event.preventDefault();
  }
});

document.addEventListener("click", (event) => {
  if (isImageTarget(event.target) && event.target.closest("a")) {
    event.preventDefault();
  }
});
