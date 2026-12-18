---
layout: home
title: Ingénieur du son au Mans
description: >-
  Ingénieur du son indépendant au Mans : prise de son, montage son et
  post-production sonore pour le cinéma et l’audiovisuel.
nav_exclude: true
---
<div class="home-hero">
  <img src="/images/p/m-01.jpg" alt="Lucien Santerre devant son poste de mixage" fetchpriority="high" />
</div>

<script type="application/ld+json">
{
  "@context": "https://schema.org",
  "@graph": [
    {
      "@type": "Person",
      "@id": {{ site.url | append: "/#person" | jsonify }},
      "name": "Lucien Santerre",
      "url": {{ site.url | append: "/" | jsonify }},
      "jobTitle": "Ingénieur du son indépendant",
      "knowsAbout": [
        "Prise de son",
        "Post-production sonore",
        "Montage son",
        "Mixage audio"
      ]
    },
    {
      "@type": "Service",
      "@id": {{ site.url | append: "/#service" | jsonify }},
      "name": "Prise de son et post-production sonore au Mans",
      "provider": {
        "@id": {{ site.url | append: "/#person" | jsonify }}
      },
      "areaServed": {
        "@type": "City",
        "name": "Le Mans"
      },
      "serviceType": [
        "Prise de son",
        "Post-production sonore",
        "Montage son",
        "Mixage audio"
      ]
    }
  ]
}
</script>
