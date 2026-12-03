const fs = require('fs');
const path = require('path');
const https = require('https');

const outputDir = path.join(__dirname, '..', 'assets', 'images', 'crops');
if (!fs.existsSync(outputDir)) {
  fs.mkdirSync(outputDir, { recursive: true });
}

// Exact Wikipedia article titles for real agricultural commodities
const wikiTitles = {
  'tomato.jpg': 'Tomato',
  'onion.jpg': 'Red onion',
  'potato.jpg': 'Potato',
  'green_chilli.jpg': 'Chili pepper',
  'cabbage.jpg': 'Cabbage',
  'cauliflower.jpg': 'Cauliflower',
  'carrot.jpg': 'Carrot',
  'beans.jpg': 'Green bean',
  'brinjal.jpg': 'Eggplant',
  'garlic.jpg': 'Garlic',
  'ginger.jpg': 'Ginger',
  'capsicum.jpg': 'Bell pepper',
  'cucumber.jpg': 'Cucumber',
  'banana.jpg': 'Banana',
  'mango.jpg': 'Mango',
  'pomegranate.jpg': 'Pomegranate',
  'papaya.jpg': 'Papaya',
  'grapes.jpg': 'Grape',
  'watermelon.jpg': 'Watermelon',
  'orange.jpg': 'Orange (fruit)',
  'apple.jpg': 'Apple',
  'lemon.jpg': 'Lemon',
  'paddy.jpg': 'Rice',
  'wheat.jpg': 'Wheat',
  'maize.jpg': 'Maize',
  'ragi.jpg': 'Eleusine coracana',
  'jowar.jpg': 'Commercial sorghum',
  'bajra.jpg': 'Pearl millet',
  'pulses.jpg': 'Lentil',
  'arecanut.jpg': 'Areca nut',
  'coconut.jpg': 'Coconut',
  'cotton.jpg': 'Cotton',
  'coffee.jpg': 'Coffee bean',
  'groundnut.jpg': 'Peanut',
  'sunflower.jpg': 'Sunflower seed',
  'byadgi_chilli.jpg': 'Byadgi chilli',
  'black_pepper.jpg': 'Black pepper',
  'cardamom.jpg': 'Cardamom',
  'turmeric.jpg': 'Turmeric',
  'sugarcane.jpg': 'Sugarcane',
  'cow_milk.jpg': 'Milk',
  'egg.jpg': 'Egg as food',
  'chicken.jpg': 'Chicken as food',
  'goat.jpg': 'Goat',
  'sheep.jpg': 'Sheep',
  'fish.jpg': 'Fish as food'
};

function getJson(url) {
  return new Promise((resolve, reject) => {
    https.get(url, { headers: { 'User-Agent': 'KrushiMithraApp/1.0 (krushimithra@gmail.com)' } }, (res) => {
      let data = '';
      res.on('data', chunk => data += chunk);
      res.on('end', () => {
        try {
          resolve(JSON.parse(data));
        } catch (e) {
          reject(new Error(`Failed to parse JSON: ${data.substring(0, 100)}`));
        }
      });
    }).on('error', reject);
  });
}

function downloadFile(url, dest) {
  return new Promise((resolve, reject) => {
    https.get(url, { headers: { 'User-Agent': 'KrushiMithraApp/1.0 (krushimithra@gmail.com)' } }, (res) => {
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
  console.log(`Fetching real Wikipedia thumbnails for ${Object.keys(wikiTitles).length} agricultural commodities...`);
  
  for (const [filename, title] of Object.entries(wikiTitles)) {
    const filePath = path.join(outputDir, filename);
    const apiUrl = `https://en.wikipedia.org/w/api.php?action=query&titles=${encodeURIComponent(title)}&prop=pageimages&format=json&pithumbsize=400`;
    
    try {
      const data = await getJson(apiUrl);
      const pages = data.query && data.query.pages ? data.query.pages : {};
      const firstPage = Object.values(pages)[0];
      
      if (firstPage && firstPage.thumbnail && firstPage.thumbnail.source) {
        const thumbUrl = firstPage.thumbnail.source;
        await downloadFile(thumbUrl, filePath);
        const stats = fs.statSync(filePath);
        console.log(`[SUCCESS] ${filename} -> "${title}" (${stats.size} bytes)`);
      } else {
        console.warn(`[WARN] No thumbnail found for "${title}", trying search...`);
        // Try opensearch or fallback
        const searchUrl = `https://en.wikipedia.org/w/api.php?action=query&generator=search&gsrsearch=${encodeURIComponent(title)}&gsrlimit=1&prop=pageimages&format=json&pithumbsize=400`;
        const searchData = await getJson(searchUrl);
        const searchPages = searchData.query && searchData.query.pages ? searchData.query.pages : {};
        const searchPage = Object.values(searchPages)[0];
        if (searchPage && searchPage.thumbnail && searchPage.thumbnail.source) {
          await downloadFile(searchPage.thumbnail.source, filePath);
          const stats = fs.statSync(filePath);
          console.log(`[SEARCH SUCCESS] ${filename} -> "${searchPage.title}" (${stats.size} bytes)`);
        } else {
          console.error(`[FAILED] Could not get image for ${filename} (${title})`);
        }
      }
    } catch (err) {
      console.error(`[ERROR] ${filename} (${title}): ${err.message}`);
    }
  }
  
  console.log('Finished downloading real agricultural images!');
}

run();
