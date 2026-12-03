const fs = require('fs');
const path = require('path');
const https = require('https');

const outputDir = path.join(__dirname, '..', 'assets', 'images', 'crops');

// High-quality, real agricultural photos (avoiding botanical drawings and prepared cooked food)
const searchItems = {
  'papaya.jpg': 'Papaya fruit',
  'maize.jpg': 'Corn cob',
  'groundnut.jpg': 'Peanuts in shell',
  'sugarcane.jpg': 'Sugarcane stalks',
  'black_pepper.jpg': 'Black peppercorn',
  'turmeric.jpg': 'Curcuma longa roots',
  'ginger.jpg': 'Fresh ginger rhizome',
  'chicken.jpg': 'Rooster',
  'egg.jpg': 'Eggs in carton',
  'fish.jpg': 'Fresh fish market',
  'banana.jpg': 'Bananas'
};

function getJson(url) {
  return new Promise((resolve, reject) => {
    https.get(url, { headers: { 'User-Agent': 'KrushiMithraApp/1.0 (contact@krushimithra.com)' } }, (res) => {
      let data = '';
      res.on('data', chunk => data += chunk);
      res.on('end', () => {
        try {
          resolve(JSON.parse(data));
        } catch (e) {
          reject(e);
        }
      });
    }).on('error', reject);
  });
}

function downloadFile(url, dest) {
  return new Promise((resolve, reject) => {
    https.get(url, { headers: { 'User-Agent': 'KrushiMithraApp/1.0 (contact@krushimithra.com)' } }, (res) => {
      if (res.statusCode >= 300 && res.statusCode < 400 && res.headers.location) {
        return downloadFile(res.headers.location, dest).then(resolve).catch(reject);
      }
      if (res.statusCode !== 200) {
        return reject(new Error(`HTTP ${res.statusCode}`));
      }
      const file = fs.createWriteStream(dest);
      res.pipe(file);
      file.on('finish', () => {
        file.close(() => resolve());
      });
    }).on('error', reject);
  });
}

async function run() {
  console.log('Refining specific commodity images to ensure real photographic quality...');
  for (const [filename, query] of Object.entries(searchItems)) {
    const dest = path.join(outputDir, filename);
    const searchUrl = `https://commons.wikimedia.org/w/api.php?action=query&generator=search&gsrsearch=${encodeURIComponent(query)}&gsrnamespace=6&gsrlimit=5&prop=imageinfo&iiprop=url&iiurlwidth=400&format=json`;
    try {
      const data = await getJson(searchUrl);
      const pages = data.query && data.query.pages ? Object.values(data.query.pages) : [];
      let downloaded = false;
      for (const page of pages) {
        if (page.imageinfo && page.imageinfo[0] && page.imageinfo[0].thumburl) {
          const thumb = page.imageinfo[0].thumburl;
          // Avoid svg or drawings
          if (!thumb.toLowerCase().endsWith('.svg') && !page.title.toLowerCase().includes('drawing') && !page.title.toLowerCase().includes('illustration')) {
            console.log(`Downloading ${filename} from "${page.title}"...`);
            await downloadFile(thumb, dest);
            console.log(`[SUCCESS] ${filename} updated (${fs.statSync(dest).size} bytes)`);
            downloaded = true;
            break;
          }
        }
      }
      if (!downloaded) {
        console.warn(`[WARN] Could not find suitable photo for ${filename} using query "${query}"`);
      }
    } catch (err) {
      console.error(`[ERROR] ${filename}: ${err.message}`);
    }
  }
  console.log('Refinement complete!');
}

run();
