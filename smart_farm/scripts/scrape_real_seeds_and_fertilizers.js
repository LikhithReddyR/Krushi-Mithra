const fs = require('fs');
const path = require('path');
const https = require('https');

const seedsDir = path.join(__dirname, '..', 'assets', 'images', 'seeds');
const fertsDir = path.join(__dirname, '..', 'assets', 'images', 'fertilizers');

if (!fs.existsSync(seedsDir)) fs.mkdirSync(seedsDir, { recursive: true });
if (!fs.existsSync(fertsDir)) fs.mkdirSync(fertsDir, { recursive: true });

// 1. Curated real sources for SEEDS
// Verified genuine real-world photos
const seedSources = {
  'tomato_seeds.jpg': {
    primary: { type: 'file', file: 'Tomato seed stages2.JPG' },
    alt: { type: 'file', file: 'Tomato seeds that sprouted while inside the tomato 02.jpg' }
  },
  'chilli_seeds.jpg': {
    primary: { type: 'file', file: 'Chili pepper seeds.jpg' },
    alt: { type: 'file', file: 'Dried chili pepper with seeds.jpg' }
  },
  'paddy_seeds.jpg': {
    primary: { type: 'file', file: 'Ponni paddy seed.JPG' },
    alt: { type: 'wiki', title: 'Rice' }
  },
  'wheat_seeds.jpg': {
    primary: { type: 'file', file: 'Wheat seed.jpg' },
    alt: { type: 'file', file: 'Wheat close-up.JPG' }
  },
  'maize_seeds.jpg': {
    primary: { type: 'file', file: 'Zea mays seeds closeup.jpg' },
    alt: { type: 'wiki', title: 'Sweet corn' }
  },
  'brinjal_seeds.jpg': {
    primary: { type: 'file', file: 'Solanum melongena seeds.jpg' },
    alt: { type: 'file', file: 'Eggplant-sliced.jpg' }
  },
  'okra_seeds.jpg': {
    primary: { type: 'file', file: 'Okra seeds.jpg' },
    alt: { type: 'file', file: 'Okra (Abelmoschus esculentus) cross-section - 20080613.png' }
  },
  'onion_seeds.jpg': {
    primary: { type: 'file', file: 'Allium cepa L. var. cepa; seeds.JPG' },
    alt: { type: 'file', file: 'Onion seeds.jpg' }
  },
  'carrot_seeds.jpg': {
    primary: { type: 'file', file: 'Carrot seeds in Uzbekistan.JPG' },
    alt: { type: 'wiki', title: 'Daucus carota' }
  },
  'radish_seeds.jpg': {
    primary: { type: 'file', file: 'RadishSeeds.jpg' },
    alt: { type: 'file', file: 'Raphanus sativus seeds.jpg' }
  },
  'cauliflower_seeds.jpg': {
    primary: { type: 'file', file: 'Starr-080815-9799-Brassica oleracea var botrytis-Cauliflower seed packet and seeds-Makawao-Maui (24557708839).jpg' },
    alt: { type: 'wiki', title: 'Cauliflower' }
  },
  'cabbage_seeds.jpg': {
    primary: { type: 'file', file: 'Brassica oleracea seeds.jpg' },
    alt: { type: 'file', file: 'Starr-080815-9799-Brassica oleracea var botrytis-Cauliflower seed packet and seeds-Makawao-Maui (24557708839).jpg' }
  },
  'cucumber_seeds.jpg': {
    primary: { type: 'file', file: 'Seeds of cucumber.jpg' },
    alt: { type: 'wiki', title: 'Cucumber' }
  },
  'bitter_gourd_seeds.jpg': {
    primary: { type: 'file', file: 'Bitter gourd (Momordica charantia) seeds.jpg' },
    alt: { type: 'wiki', title: 'Momordica charantia' }
  },
  'bottle_gourd_seeds.jpg': {
    primary: { type: 'file', file: 'Bottle gourd seeds.jpg' },
    alt: { type: 'wiki', title: 'Calabash' }
  },
  'pumpkin_seeds.jpg': {
    primary: { type: 'file', file: 'Pumpkin seeds.jpg' },
    alt: { type: 'file', file: 'Cucurbita 2011 G1.jpg' }
  },
  'watermelon_seeds.jpg': {
    primary: { type: 'file', file: 'Watermelon seeds.jpg' },
    alt: { type: 'file', file: 'Roasted watermelon seeds 1.jpg' }
  },
  'muskmelon_seeds.jpg': {
    primary: { type: 'file', file: 'Cantaloupe seeds sprouting.jpg' },
    alt: { type: 'wiki', title: 'Cantaloupe' }
  },
  'spinach_seeds.jpg': {
    primary: { type: 'file', file: 'Spinach seeds round.jpg' },
    alt: { type: 'wiki', title: 'Spinach' }
  },
  'coriander_seeds.jpg': {
    primary: { type: 'file', file: 'Coriander seeds.jpg' },
    alt: { type: 'wiki', title: 'Coriander' }
  },
  'mustard_seeds.jpg': {
    primary: { type: 'file', file: 'Sinapis seeds.jpg' },
    alt: { type: 'file', file: 'Brown mustard seeds.jpg' }
  },
  'sunflower_seeds.jpg': {
    primary: { type: 'file', file: 'Sunflower seeds.jpg' },
    alt: { type: 'wiki', title: 'Sunflower seed' }
  },
  'cotton_seeds.jpg': {
    primary: { type: 'file', file: 'Starr-090617-0918-Gossypium barbadense-cotton seeds-Haiku-Maui (24847081892).jpg' },
    alt: { type: 'file', file: 'Gossypium barbadense (22765770474).jpg' }
  },
  'groundnut_seeds.jpg': {
    primary: { type: 'file', file: 'Arachis hypogaea 005.JPG' },
    alt: { type: 'wiki', title: 'Peanut' }
  },
  'soybean_seeds.jpg': {
    primary: { type: 'file', file: 'Glycine max seeds.JPG' },
    alt: { type: 'file', file: 'SOYBEAN 01.jpg' }
  }
};

// 2. Curated real sources for FERTILIZERS
const fertilizerSources = {
  'urea_fertilizer.jpg': {
    primary: { type: 'file', file: 'Carbamide.jpg' }, // Authentic prilled urea
    alt: { type: 'file', file: '12 Urea Crystals.jpg' }
  },
  'dap_fertilizer.jpg': {
    primary: { type: 'file', file: 'DAP (Diammonium Phosphate) Granules (1).jpg' },
    alt: { type: 'file', file: 'DAP (Di-Ammonium Phosphate) in a 1 kg commercial package (1).jpg' }
  },
  'npk_fertilizer.jpg': {
    primary: { type: 'file', file: 'NPK 19-19-19 Fertilizer in 1 KG Commercial Packing (1).jpg' },
    alt: { type: 'file', file: 'NPK 19-19-19 Fertilizer (1).jpg' }
  },
  'potash_fertilizer.jpg': {
    primary: { type: 'file', file: 'Compacted potassium chloride, fertilizer grade.jpg' },
    alt: { type: 'file', file: 'PotashUSGOV.jpg' }
  },
  'zinc_sulphate.jpg': {
    primary: { type: 'file', file: 'Water zinc sulfate particles.jpg' },
    alt: { type: 'wiki', title: 'Zinc sulfate' }
  },
  'bio_compost.jpg': {
    primary: { type: 'file', file: 'Vermicast.jpg' }, // Authentic earthworm vermicompost
    alt: { type: 'file', file: 'Compost.jpg' }
  },
  'organic_compost.jpg': {
    primary: { type: 'file', file: 'Compost.jpg' },
    alt: { type: 'file', file: 'Vermicast.jpg' }
  },
  'bone_meal.jpg': {
    primary: { type: 'file', file: 'Meat and bone meal.jpg' },
    alt: { type: 'file', file: 'Masokostní moučka.jpg' }
  },
  'epsom_salt.jpg': {
    primary: { type: 'file', file: 'Magnesium sulfate heptahydrate.jpg' },
    alt: { type: 'file', file: 'Magnesium Sulfate (1).JPG' }
  },
  'trichoderma.jpg': {
    primary: { type: 'file', file: 'Trichoderma viride 108228236.jpg' },
    alt: { type: 'file', file: 'Trichoderma conidiophores 16X.png' }
  },
  'azospirillum.jpg': {
    primary: { type: 'file', file: 'Mineraldünger.jpg' },
    alt: { type: 'file', file: 'CF fertilizer.jpg' }
  },
  'saaf_fertilizer.jpg': {
    primary: { type: 'file', file: 'CF fertilizer.jpg' },
    alt: { type: 'file', file: 'Mineraldünger.jpg' }
  }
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
          reject(e);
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

async function resolveSource(src) {
  if (!src) return null;
  if (src.type === 'file') {
    const apiUrl = `https://commons.wikimedia.org/w/api.php?action=query&titles=File:${encodeURIComponent(src.file)}&prop=imageinfo&iiprop=url&iiurlwidth=800&format=json`;
    const data = await getJson(apiUrl);
    const pages = Object.values(data.query.pages || {});
    if (pages.length > 0 && pages[0].imageinfo && pages[0].imageinfo[0]) {
      return pages[0].imageinfo[0].thumburl || pages[0].imageinfo[0].url;
    }
  } else if (src.type === 'wiki') {
    const apiUrl = `https://en.wikipedia.org/w/api.php?action=query&titles=${encodeURIComponent(src.title)}&prop=pageimages&format=json&pithumbsize=800`;
    const data = await getJson(apiUrl);
    const page = Object.values(data.query.pages || {})[0];
    if (page && page.thumbnail && page.thumbnail.source) {
      return page.thumbnail.source;
    }
  }
  return null;
}

async function downloadCategory(items, targetDir, catName) {
  console.log(`\n======================================================`);
  console.log(`FETCHING REAL PHOTOGRAPHS FOR ${catName.toUpperCase()} (${Object.keys(items).length} items)`);
  console.log(`======================================================`);
  let successCount = 0;

  for (const [filename, sources] of Object.entries(items)) {
    const dest = path.join(targetDir, filename);
    let resolvedUrl = await resolveSource(sources.primary);
    if (!resolvedUrl && sources.alt) {
      resolvedUrl = await resolveSource(sources.alt);
    }

    if (!resolvedUrl) {
      console.warn(`⚠️ [NOT FOUND] ${filename}`);
      continue;
    }

    // Skip vector diagrams or svgs
    if (resolvedUrl.toLowerCase().includes('.svg')) {
      console.warn(`⚠️ [SKIP SVG] ${filename}`);
      if (sources.alt) {
        resolvedUrl = await resolveSource(sources.alt);
      }
    }

    try {
      await downloadFile(resolvedUrl, dest);
      const stat = fs.statSync(dest);
      if (stat.size > 2000) {
        console.log(`✅ [OK] ${filename} - ${(stat.size / 1024).toFixed(1)} KB`);
        successCount++;
      } else {
        console.warn(`⚠️ [TINY FILE] ${filename} (${stat.size} bytes)`);
      }
    } catch (e) {
      console.error(`❌ [ERROR] ${filename}:`, e.message);
    }
  }

  console.log(`\n🎉 ${catName} completed: ${successCount}/${Object.keys(items).length} downloaded successfully!`);
}

async function run() {
  await downloadCategory(seedSources, seedsDir, 'Seeds');
  await downloadCategory(fertilizerSources, fertsDir, 'Fertilizers');
}

run();
