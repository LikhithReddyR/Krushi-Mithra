const fs = require('fs');
const path = require('path');
const https = require('https');

const outputDir = path.join(__dirname, '..', 'assets', 'images', 'crops');

const exactFiles = {
  'ginger.jpg': 'Fresh ginger rhizome 01.jpg',
  'maize.jpg': 'Corncobs.jpg',
  'sugarcane.jpg': 'Sugar cane pieces.jpg',
  'banana.jpg': 'Bananas white background DS.jpg',
  'papaya.jpg': 'Papaya cross section bck.jpg'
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
  for (const [filename, wikiFile] of Object.entries(exactFiles)) {
    const dest = path.join(outputDir, filename);
    const apiUrl = `https://commons.wikimedia.org/w/api.php?action=query&titles=File:${encodeURIComponent(wikiFile)}&prop=imageinfo&iiprop=url&iiurlwidth=400&format=json`;
    try {
      const data = await getJson(apiUrl);
      const pages = Object.values(data.query.pages);
      if (pages.length > 0 && pages[0].imageinfo && pages[0].imageinfo[0]) {
        const thumbUrl = pages[0].imageinfo[0].thumburl;
        console.log(`Downloading ${filename} from "${wikiFile}"...`);
        await downloadFile(thumbUrl, dest);
        console.log(`[SUCCESS] ${filename} updated (${fs.statSync(dest).size} bytes)`);
      } else {
        console.warn(`[WARN] File:${wikiFile} not found directly, searching...`);
        const searchUrl = `https://commons.wikimedia.org/w/api.php?action=query&generator=search&gsrsearch=${encodeURIComponent(wikiFile)}&gsrnamespace=6&gsrlimit=3&prop=imageinfo&iiprop=url&iiurlwidth=400&format=json`;
        const sdata = await getJson(searchUrl);
        const spages = Object.values(sdata.query.pages);
        if (spages.length > 0 && spages[0].imageinfo && spages[0].imageinfo[0]) {
          const thumbUrl = spages[0].imageinfo[0].thumburl;
          console.log(`Downloading ${filename} from search "${spages[0].title}"...`);
          await downloadFile(thumbUrl, dest);
          console.log(`[SEARCH SUCCESS] ${filename} updated (${fs.statSync(dest).size} bytes)`);
        }
      }
    } catch (e) {
      console.error(`[ERROR] ${filename}: ${e.message}`);
    }
  }
}

run();
