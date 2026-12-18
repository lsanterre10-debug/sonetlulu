---
layout: page-no-title
title: Photographies autour du son
permalink: /fragments/
description: Galerie de photographies de studios, de prises de son et de projets audiovisuels de Lucien Santerre.
---

<section class="fragments-page" aria-label="Galerie de photographies">
  <h1 class="fragments-page-title visually-hidden">Photographies autour du son</h1>
  <ul class="fragments-gallery" aria-label="Galerie de photographies">
    {% for photo in site.data.fragments %}
      {% assign public_path = '/images/p/' | append: photo.file | relative_url %}
    <li class="fragments-gallery-item">
      <img src="{{ public_path }}" alt="{{ photo.alt | escape }}" loading="lazy" decoding="async">
    </li>
    {% endfor %}
  </ul>
</section>
