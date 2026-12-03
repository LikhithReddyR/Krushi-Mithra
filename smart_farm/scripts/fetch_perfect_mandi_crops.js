const fs = require('fs');
const path = require('path');
const https = require('https');

const outputDir = path.join(__dirname, '..', 'assets', 'images', 'crops');
if (!fs.existsSync(outputDir)) {
  fs.mkdirSync(outputDir, { recursive: true });
}

// 1. Exact high-priority mapping: filename -> Wikipedia article title OR Wikimedia File: title
const cropSources = {
  // Cereals & Grains
  'maize.jpg': { type: 'wiki', title: 'Sweet corn' }, // Fresh bright yellow sweet corn
  'wheat.jpg': { type: 'file', file: 'Wheat close-up.JPG' }, // Golden wheat ears close-up
  'paddy.jpg': { type: 'wiki', title: 'Rice' },
  'ragi.jpg': { type: 'file', file: 'Finger millet.jpg' }, // Authentic ragi finger millet head
  'jowar.jpg': { type: 'file', file: 'Sorghum bicolor.JPG' }, // Authentic jowar sorghum head
  'bajra.jpg': { type: 'wiki', title: 'Pearl millet' },

  // Pulses & Dals
  'pulses.jpg': { type: 'wiki', title: 'Lentil' },
  'bengal_gram.jpg': { type: 'wiki', title: 'Chickpea' },
  'red_gram.jpg': { type: 'wiki', title: 'Pigeon pea' },
  'green_gram.jpg': { type: 'wiki', title: 'Mung bean' },
  'black_gram.jpg': { type: 'wiki', title: 'Vigna mungo' },
  'soyabean.jpg': { type: 'wiki', title: 'Soybean' },

  // Vegetables
  'tomato.jpg': { type: 'wiki', title: 'Tomato' },
  'onion.jpg': { type: 'wiki', title: 'Red onion' },
  'potato.jpg': { type: 'wiki', title: 'Potato' },
  'green_chilli.jpg': { type: 'wiki', title: 'Chili pepper' },
  'cabbage.jpg': { type: 'wiki', title: 'Cabbage' },
  'cauliflower.jpg': { type: 'wiki', title: 'Cauliflower' },
  'carrot.jpg': { type: 'wiki', title: 'Carrot' },
  'beans.jpg': { type: 'wiki', title: 'Green bean' },
  'brinjal.jpg': { type: 'wiki', title: 'Eggplant' },
  'garlic.jpg': { type: 'wiki', title: 'Garlic' },
  'ginger.jpg': { type: 'wiki', title: 'Ginger' },
  'capsicum.jpg': { type: 'wiki', title: 'Bell pepper' },
  'cucumber.jpg': { type: 'wiki', title: 'Cucumber' },
  'bhindi.jpg': { type: 'wiki', title: 'Okra' },
  'drumstick.jpg': { type: 'file', file: 'Drumstick tree (Moringa oleifera).jpg' },
  'bitter_gourd.jpg': { type: 'wiki', title: 'Momordica charantia' },
  'bottle_gourd.jpg': { type: 'wiki', title: 'Calabash' },
  'ridge_gourd.jpg': { type: 'wiki', title: 'Luffa acutangula' },
  'radish.jpg': { type: 'wiki', title: 'Radish' },
  'beetroot.jpg': { type: 'wiki', title: 'Beetroot' },
  'green_peas.jpg': { type: 'wiki', title: 'Pea' },
  'coriander.jpg': { type: 'wiki', title: 'Coriander' },
  'spinach.jpg': { type: 'wiki', title: 'Spinach' },
  'mint.jpg': { type: 'wiki', title: 'Spearmint' },

  // Fruits
  'banana.jpg': { type: 'wiki', title: 'Banana' },
  'mango.jpg': { type: 'wiki', title: 'Mango' },
  'pomegranate.jpg': { type: 'wiki', title: 'Pomegranate' },
  'papaya.jpg': { type: 'wiki', title: 'Papaya' },
  'grapes.jpg': { type: 'wiki', title: 'Grape' },
  'watermelon.jpg': { type: 'wiki', title: 'Watermelon' },
  'orange.jpg': { type: 'wiki', title: 'Orange (fruit)' },
  'apple.jpg': { type: 'wiki', title: 'Apple' },
  'lemon.jpg': { type: 'wiki', title: 'Lemon' },
  'guava.jpg': { type: 'wiki', title: 'Guava' },
  'sapota.jpg': { type: 'wiki', title: 'Manilkara zapota' },
  'pineapple.jpg': { type: 'wiki', title: 'Pineapple' },
  'muskmelon.jpg': { type: 'wiki', title: 'Cantaloupe' },
  'jackfruit.jpg': { type: 'wiki', title: 'Jackfruit' },

  // Spices & Commercial
  'arecanut.jpg': { type: 'wiki', title: 'Areca nut' },
  'coconut.jpg': { type: 'wiki', title: 'Coconut' },
  'cotton.jpg': { type: 'wiki', title: 'Cotton' },
  'coffee.jpg': { type: 'wiki', title: 'Coffee bean' },
  'groundnut.jpg': { type: 'wiki', title: 'Peanut' },
  'sunflower.jpg': { type: 'wiki', title: 'Sunflower seed' },
  'byadgi_chilli.jpg': { type: 'wiki', title: 'Byadgi chilli' },
  'black_pepper.jpg': { type: 'wiki', title: 'Black pepper' },
  'cardamom.jpg': { type: 'wiki', title: 'Cardamom' },
  'turmeric.jpg': { type: 'wiki', title: 'Turmeric' },
  'sugarcane.jpg': { type: 'wiki', title: 'Sugarcane' },
  'cashew.jpg': { type: 'wiki', title: 'Cashew' },
  'tamarind.jpg': { type: 'wiki', title: 'Tamarind' },
  'sesame.jpg': { type: 'wiki', title: 'Sesame' },
  'mustard.jpg': { type: 'wiki', title: 'Mustard seed' },
  'jaggery.jpg': { type: 'wiki', title: 'Jaggery' },

  // Flowers
  'marigold.jpg': { type: 'wiki', title: 'Tagetes' },
  'jasmine.jpg': { type: 'wiki', title: 'Jasminum sambac' },
  'rose.jpg': { type: 'wiki', title: 'Rose' },

  // Livestock & Dairy
  'cow_milk.jpg': { type: 'wiki', title: 'Milk' },
  'egg.jpg': { type: 'wiki', title: 'Egg as food' },
  'chicken.jpg': { type: 'wiki', title: 'Chicken as food' },
  'goat.jpg': { type: 'wiki', title: 'Goat' },
  'sheep.jpg': { type: 'wiki', title: 'Sheep' },
  'fish.jpg': { type: 'wiki', title: 'Fish as food' },

  // Category Fallbacks (when an unlisted crop arrives from live Mandi API)
  'vegetables_fallback.jpg': { type: 'wiki', title: 'Vegetable' },
  'fruits_fallback.jpg': { type: 'wiki', title: 'Fruit' },
  'grains_fallback.jpg': { type: 'wiki', title: 'Cereal' },
  'spices_fallback.jpg': { type: 'wiki', title: 'Spice' },
  'agriculture_fallback.jpg': { type: 'wiki', title: 'Agriculture' }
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

async function resolveThumbUrl(source) {
  if (source.type === 'file') {
    const apiUrl = `https://commons.wikimedia.org/w/api.php?action=query&titles=File:${encodeURIComponent(source.file)}&prop=imageinfo&iiprop=url&iiurlwidth=400&format=json`;
    const data = await getJson(apiUrl);
    const pages = Object.values(data.query.pages);
    if (pages.length > 0 && pages[0].imageinfo && pages[0].imageinfo[0]) {
      return pages[0].imageinfo[0].thumburl;
    }
  } else if (source.type === 'wiki') {
    const apiUrl = `https://en.wikipedia.org/w/api.php?action=query&titles=${encodeURIComponent(source.title)}&prop=pageimages&format=json&pithumbsize=400`;
    const data = await getJson(apiUrl);
    const page = Object.values(data.query.pages)[0];
    if (page && page.thumbnail && page.thumbnail.source) {
      return page.thumbnail.source;
    }
  }
  return null;
}

async function run() {
  console.log(`Starting real photography download for ${Object.keys(cropSources).length} Mandi commodities...`);
  let successCount = 0;

  for (const [filename, source] of Object.entries(cropSources)) {
    const dest = path.join(outputDir, filename);

    try {
      const thumbUrl = await resolveThumbUrl(source);
      if (!thumbUrl) {
        console.warn(`⚠️ Could not resolve thumb for ${filename} (${JSON.stringify(source)})`);
        continue;
      }

      if (thumbUrl.toLowerCase().endsWith('.svg.png') || thumbUrl.toLowerCase().endsWith('.svg')) {
        console.warn(`[SKIP SVG] ${filename}`);
        continue;
      }

      await downloadFile(thumbUrl, dest);
      const size = fs.statSync(dest).size;
      console.log(`✅ ${filename} (${size} bytes) from ${source.title || source.file}`);
      successCount++;
    } catch (e) {
      console.error(`❌ Error on ${filename}:`, e.message);
    }
  }

  console.log(`\n🎉 Download complete! ${successCount}/${Object.keys(cropSources).length} images updated.`);
}

run();
