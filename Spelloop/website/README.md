# Spelloop pages for smftech.co.uk

`spelloop/` (main page, privacy, support) and `assets/` (icon) use the site's own template, stylesheet and script, copied from the live Spelling Check pages on 30 December 2026.

The site is published as one upload, so add these to the site's source folder on the Mac and publish the whole site from there. Publishing this folder on its own would remove every other page.

1. Copy both folders into the site folder:

   ```bash
   cp -R website/spelloop website/assets /path/to/site/
   ```

2. Add Spelloop to the product strip in the header of the other pages, after Spelling Check:

   ```html
   <a href="/spelloop/">Spelloop</a>
   ```

3. Add this card after the Spelling Check card on the home page and on `/ios/`:

   ```html
   <a class="card" href="/spelloop/">
     <div class="card-top">
       <img class="card-icon" src="/assets/spelloop-icon.png" alt="" width="64" height="64" style="border-radius:22.5%">
       <span class="tag">iPhone and iPad app · £1.49</span>
     </div>
     <h3>Spelloop</h3>
     <p>Colourful 3D word searches made from UK school spelling lists, Years 1 to 11. Loop the word, then spell it from memory. Pay once, no ads.</p>
     <span class="more">Explore Spelloop <span class="arrow">→</span></span>
   </a>
   ```

4. Add to `sitemap.xml`:

   ```xml
   <url><loc>https://smftech.co.uk/spelloop/</loc><lastmod>2026-12-30</lastmod></url>
   <url><loc>https://smftech.co.uk/spelloop/support/</loc><lastmod>2026-12-30</lastmod></url>
   <url><loc>https://smftech.co.uk/spelloop/privacy/</loc><lastmod>2026-12-30</lastmod></url>
   ```

When the app is on sale, replace "Coming soon to the App Store." with the download button.
