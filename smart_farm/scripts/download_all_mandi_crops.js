const fs = require('fs');
const path = require('path');
const https = require('https');

const outputDir = path.join(__dirname, '..', 'assets', 'images', 'crops');
if (!fs.existsSync(outputDir)) {
  fs.mkdirSync(outputDir, { recursive: true });
}

// Curated Wikipedia and Wikimedia Commons titles for real agricultural photography
const crops = {
  // Cereals & Grains
  'maize.jpg': 'Sweet corn', // Bright yellow fresh sweet corn
  'wheat.jpg': 'Wheat', // Golden wheat
  'paddy.jpg': 'Rice',
  'ragi.jpg': 'Eleusine coracana',
  'jowar.jpg': 'Commercial sorghum',
  'bajra.jpg': 'Pearl millet',

  // Pulses & Dals
  'pulses.jpg': 'Lentil',
  'bengal_gram.jpg': 'Chickpea',
  'red_gram.jpg': 'Pigeon pea',
  'green_gram.jpg': 'Mung bean',
  'black_gram.jpg': 'Vigna mungo',
  'soyabean.jpg': 'Soybean',

  // Vegetables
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
  'bhindi.jpg': 'Okra',
  'drumstick.jpg': 'Moringa oleifera',
  'bitter_gourd.jpg': 'Momordica charantia',
  'bottle_gourd.jpg': 'Calabash',
  'ridge_gourd.jpg': 'Luffa acutangula',
  'radish.jpg': 'Radish',
  'beetroot.jpg': 'Beetroot',
  'green_peas.jpg': 'Pea',
  'coriander.jpg': 'Coriander',
  'spinach.jpg': 'Spinach',
  'mint.jpg': 'Spearmint',

  // Fruits
  'banana.jpg': 'Banana',
  'mango.jpg': 'Mango',
  'pomegranate.jpg': 'Pomegranate',
  'papaya.jpg': 'Papaya',
  'grapes.jpg': 'Grape',
  'watermelon.jpg': 'Watermelon',
  'orange.jpg': 'Orange (fruit)',
  'apple.jpg': 'Apple',
  'lemon.jpg': 'Lemon',
  'guava.jpg': 'Guava',
  'sapota.jpg': 'Manilkara zapota',
  'pineapple.jpg': 'Pineapple',
  'muskmelon.jpg': 'Cantaloupe',
  'jackfruit.jpg': 'Jackfruit',

  // Spices & Commercial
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
  'cashew.jpg': 'Cashew',
  'tamarind.jpg': 'Tamarind',
  'sesame.jpg': 'Sesame',
  'mustard.jpg': 'Mustard seed',
  'jaggery.jpg': 'Jaggery',

  // Flowers
  'marigold.jpg': 'Tagetes',
  'jasmine.jpg': 'Jasminum sambac',
  'rose.jpg': 'Rose',

  // Livestock & Dairy
  'cow_milk.jpg': 'Milk',
  'egg.jpg': 'Egg as food',
  'chicken.jpg': 'Chicken as food',
  'goat.jpg': 'Goat',
  'sheep.jpg': 'Sheep',
  'fish.jpg': 'Fish as food',

  // Category Fallbacks (when an unlisted crop arrives from live Mandi API)
  'vegetables_fallback.jpg': 'Vegetable',
  'fruits_fallback.jpg': 'Fruit',
  'grains_fallback.jpg': 'Cereal',
  'spices_fallback.jpg': 'Spice',
  'agriculture_fallback.jpg': 'Agriculture'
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
  console.log(`Starting real photography download for ${Object.keys(crops).length} Mandi commodities...`);
  let successCount = 0;

  for (const [filename, wikiTitle] of Object.entries(crops)) {
    const dest = path.join(outputDir, filename);
    const apiUrl = `https://en.wikipedia.org/w/api.php?action=query&titles=${encodeURIComponent(wikiTitle)}&prop=pageimages&format=json&pithumbsize=400`;

    try {
      const data = await getJson(apiUrl);
      const page = Object.values(data.query.pages)[0];

      if (page && page.thumbnail && page.thumbnail.source) {
        let thumbUrl = page.thumbnail.source;
        // Skip SVG or icons
        if (thumbUrl.toLowerCase().endsWith('.svg.png') || thumbUrl.toLowerCase().endsWith('.svg')) {
          console.warn(`[SKIP SVG] ${filename} from ${wikiTitle}`);
        } else {
          await downloadFile(thumbUrl, dest);
          const size = fs.statSync(dest).size;
          console.log(`[SUCCESS] ${filename} downloaded (${size} bytes)`);
          successCount++;
          continue;
        }
      }

      // If pageimage didn't find good photo, search Wikimedia Commons
      console.log(`Searching Wikimedia Commons for "${wikiTitle}"...`);
      const searchUrl = `https://commons.wikimedia.org/w/api.php?action=query&generator=search&gsrsearch=${encodeURIComponent(wikiTitle + ' fruit OR vegetable OR agriculture')}&gsrnamespace=6&gsrlimit=5&prop=imageinfo&iiprop=url&iiurlwidth=400&format=json`;
      const sData = await getJson(searchUrl);
      const sPages = sData.query && sData.query.pages ? Object.values(sData.query.pages) : [];

      let found = false;
      for (const sp of sPages) {
        if (sp.imageinfo && sp.imageinfo[0] && sp.imageinfo[0].thumburl) {
          const tUrl = sp.imageinfo[0].thumburl;
          if (!tUrl.toLowerCase().endsWith('.svg.png') && !tUrl.toLowerCase().endsWith('.svg')) {
            await downloadFile(tUrl, dest);
            const size = fs.statSync(dest).size;
            console.log(`[SEARCH SUCCESS] ${filename} downloaded from "${sp.title}" (${size} bytes)`);
            successCount++;
            found = true;
            break;
          }
        }
      }

      if (!found) {
        console.warn(`⚠️ Could not download ${filename}`);
      }
    } catch (e) {
      console.error(`❌ Error on ${filename}:`, e.message);
    }
  }

  console.log(`\n🎉 Download complete! ${successCount}/${Object.keys(crops).length} images updated.`);
}

run();
