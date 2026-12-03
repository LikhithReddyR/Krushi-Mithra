const fs = require('fs');
const path = require('path');
const https = require('https');

const outputDir = path.join(__dirname, '..', 'assets', 'images', 'crops');
if (!fs.existsSync(outputDir)) {
  fs.mkdirSync(outputDir, { recursive: true });
}

const cropImages = {
  'tomato.jpg': 'https://images.unsplash.com/photo-1592924357228-91a4daadcfea?w=400&q=80',
  'onion.jpg': 'https://images.unsplash.com/photo-1618512496248-a07fe83aa8cb?w=400&q=80',
  'potato.jpg': 'https://images.unsplash.com/photo-1518977676601-b53f82aba655?w=400&q=80',
  'green_chilli.jpg': 'https://images.unsplash.com/photo-1588252303782-cb80119abd6d?w=400&q=80',
  'cabbage.jpg': 'https://images.unsplash.com/photo-1598170845058-32b9d6a5c317?w=400&q=80',
  'cauliflower.jpg': 'https://images.unsplash.com/photo-1568584711075-3d021a7c3ca3?w=400&q=80',
  'carrot.jpg': 'https://images.unsplash.com/photo-1598170845058-32b9d6a5c317?w=400&q=80',
  'beans.jpg': 'https://images.unsplash.com/photo-1551782450-a2132b4ba21d?w=400&q=80',
  'brinjal.jpg': 'https://images.unsplash.com/photo-1615485500704-8e990f9900f7?w=400&q=80',
  'garlic.jpg': 'https://images.unsplash.com/photo-1540148426945-6cf22a6b2383?w=400&q=80',
  'ginger.jpg': 'https://images.unsplash.com/photo-1615485290382-441e4d049cb5?w=400&q=80',
  'capsicum.jpg': 'https://images.unsplash.com/photo-1563565375-f3fdfdbefa83?w=400&q=80',
  'cucumber.jpg': 'https://images.unsplash.com/photo-1449300079323-02e209d9d3a6?w=400&q=80',
  'banana.jpg': 'https://images.unsplash.com/photo-1571771894821-ce9b6c11b08e?w=400&q=80',
  'mango.jpg': 'https://images.unsplash.com/photo-1553279768-865429fa0078?w=400&q=80',
  'pomegranate.jpg': 'https://images.unsplash.com/photo-1615485290176-6db8e8958156?w=400&q=80',
  'papaya.jpg': 'https://images.unsplash.com/photo-1517282009859-f000ec3b26fe?w=400&q=80',
  'grapes.jpg': 'https://images.unsplash.com/photo-1537640538966-79f369143f8f?w=400&q=80',
  'watermelon.jpg': 'https://images.unsplash.com/photo-1587049352846-4a222e784d38?w=400&q=80',
  'orange.jpg': 'https://images.unsplash.com/photo-1547514701-42782101795e?w=400&q=80',
  'apple.jpg': 'https://images.unsplash.com/photo-1560806887-1e4cd0b6cbd6?w=400&q=80',
  'lemon.jpg': 'https://images.unsplash.com/photo-1533038590840-1cde6e668a91?w=400&q=80',
  'paddy.jpg': 'https://images.unsplash.com/photo-1586201375761-83865001e31c?w=400&q=80',
  'wheat.jpg': 'https://images.unsplash.com/photo-1574323347407-f5e1ad6d020b?w=400&q=80',
  'maize.jpg': 'https://images.unsplash.com/photo-1551754655-cd27e38d2076?w=400&q=80',
  'ragi.jpg': 'https://images.unsplash.com/photo-1586201375761-83865001e31c?w=400&q=80',
  'jowar.jpg': 'https://images.unsplash.com/photo-1586201375761-83865001e31c?w=400&q=80',
  'bajra.jpg': 'https://images.unsplash.com/photo-1586201375761-83865001e31c?w=400&q=80',
  'pulses.jpg': 'https://images.unsplash.com/photo-1515543237350-b3eea1ec8082?w=400&q=80',
  'arecanut.jpg': 'https://images.unsplash.com/photo-1509316975850-ff9c5deb0cd9?w=400&q=80',
  'coconut.jpg': 'https://images.unsplash.com/photo-1544378730-8b5104b18790?w=400&q=80',
  'cotton.jpg': 'https://images.unsplash.com/photo-1606041008023-472dfb5e530f?w=400&q=80',
  'coffee.jpg': 'https://images.unsplash.com/photo-1514432324607-a09d9b4aefdd?w=400&q=80',
  'groundnut.jpg': 'https://images.unsplash.com/photo-1567892328121-6677c7f39446?w=400&q=80',
  'sunflower.jpg': 'https://images.unsplash.com/photo-1597848212624-a19eb35e2651?w=400&q=80',
  'byadgi_chilli.jpg': 'https://images.unsplash.com/photo-1596040033229-a9821ebd058d?w=400&q=80',
  'black_pepper.jpg': 'https://images.unsplash.com/photo-1599940824399-b87987ceb72a?w=400&q=80',
  'cardamom.jpg': 'https://images.unsplash.com/photo-1599940824399-b87987ceb72a?w=400&q=80',
  'turmeric.jpg': 'https://images.unsplash.com/photo-1615485290382-441e4d049cb5?w=400&q=80',
  'sugarcane.jpg': 'https://images.unsplash.com/photo-1551754655-cd27e38d2076?w=400&q=80',
  'cow_milk.jpg': 'https://images.unsplash.com/photo-1550583724-b2692b85b150?w=400&q=80',
  'egg.jpg': 'https://images.unsplash.com/photo-1506976785307-8732e854ad03?w=400&q=80',
  'chicken.jpg': 'https://images.unsplash.com/photo-1587593810167-a84920ea0781?w=400&q=80',
  'goat.jpg': 'https://images.unsplash.com/photo-1524024973431-2ad916746881?w=400&q=80',
  'sheep.jpg': 'https://images.unsplash.com/photo-1484557052118-f32bd25b45b5?w=400&q=80',
  'fish.jpg': 'https://images.unsplash.com/photo-1534043464124-3be32fe00099?w=400&q=80'
};

function downloadImage(url, dest) {
  return new Promise((resolve, reject) => {
    https.get(url, (res) => {
      if (res.statusCode >= 300 && res.statusCode < 400 && res.headers.location) {
        return downloadImage(res.headers.location, dest).then(resolve).catch(reject);
      }
      if (res.statusCode !== 200) {
        return reject(new Error(`Failed with status ${res.statusCode}`));
      }
      const file = fs.createWriteStream(dest);
      res.pipe(file);
      file.on('finish', () => {
        file.close(() => resolve());
      });
    }).on('error', (err) => {
      reject(err);
    });
  });
}

async function run() {
  console.log(`Starting real crop images download into ${outputDir}...`);
  for (const [filename, url] of Object.entries(cropImages)) {
    const filePath = path.join(outputDir, filename);
    try {
      await downloadImage(url, filePath);
      const stats = fs.statSync(filePath);
      console.log(`Downloaded ${filename} (${stats.size} bytes)`);
    } catch (err) {
      console.error(`Error downloading ${filename}: ${err.message}`);
    }
  }
  console.log('All real images downloaded successfully!');
}

run();
