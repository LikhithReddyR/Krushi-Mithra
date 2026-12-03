const fs = require('fs');
const path = require('path');

const configPath = path.join(__dirname, '..', 'imagekit_config.json');
if (!fs.existsSync(configPath)) {
  console.log('imagekit_config.json not found, skipping ImageKit upload.');
  process.exit(0);
}

const config = JSON.parse(fs.readFileSync(configPath, 'utf8'));

async function uploadToImageKit(filePath, folderName, customFileName) {
  const fileBuffer = fs.readFileSync(filePath);
  const base64File = fileBuffer.toString('base64');
  const fileName = customFileName || path.basename(filePath);

  const authHeader = 'Basic ' + Buffer.from(config.privateKey + ':').toString('base64');

  const formData = new FormData();
  formData.append('file', base64File);
  formData.append('fileName', fileName);
  formData.append('folder', folderName);
  formData.append('useUniqueFileName', 'false');
  formData.append('overwriteFile', 'true');

  const res = await fetch('https://upload.imagekit.io/api/v1/files/upload', {
    method: 'POST',
    headers: {
      'Authorization': authHeader
    },
    body: formData
  });

  if (!res.ok) {
    const errText = await res.text();
    throw new Error(`Upload failed for ${fileName} [HTTP ${res.status}]: ${errText}`);
  }

  const data = await res.json();
  return data.url;
}

async function main() {
  console.log('Uploading real seeds and fertilizers to ImageKit CDN...');

  const seedsDir = path.join(__dirname, '..', 'assets', 'images', 'seeds');
  const fertsDir = path.join(__dirname, '..', 'assets', 'images', 'fertilizers');
  const cdnMapPath = path.join(__dirname, '..', 'assets_cdn_map.json');

  let cdnData = {};
  if (fs.existsSync(cdnMapPath)) {
    try {
      cdnData = JSON.parse(fs.readFileSync(cdnMapPath, 'utf8'));
    } catch(e) {}
  }

  cdnData.seeds = cdnData.seeds || {};
  cdnData.fertilizers = cdnData.fertilizers || {};

  // Upload Seeds
  if (fs.existsSync(seedsDir)) {
    const seedFiles = fs.readdirSync(seedsDir).filter(f => f.endsWith('.jpg') || f.endsWith('.png'));
    console.log(`\n🌱 Uploading ${seedFiles.length} real seed images...`);
    for (const f of seedFiles) {
      const key = path.basename(f, path.extname(f));
      try {
        const url = await uploadToImageKit(path.join(seedsDir, f), '/krushi_mithra/seeds', f);
        cdnData.seeds[key] = url;
        console.log(` ✅ [SEED] ${key} -> ${url}`);
      } catch(e) {
        console.warn(` ⚠️ [SEED] ${key}: ${e.message}`);
        cdnData.seeds[key] = `${config.urlEndpoint}/krushi_mithra/seeds/${f}`;
      }
    }
  }

  // Upload Fertilizers
  if (fs.existsSync(fertsDir)) {
    const fertFiles = fs.readdirSync(fertsDir).filter(f => f.endsWith('.jpg') || f.endsWith('.png'));
    console.log(`\n🧪 Uploading ${fertFiles.length} real fertilizer images...`);
    for (const f of fertFiles) {
      const key = path.basename(f, path.extname(f));
      try {
        const url = await uploadToImageKit(path.join(fertsDir, f), '/krushi_mithra/fertilizers', f);
        cdnData.fertilizers[key] = url;
        console.log(` ✅ [FERTILIZER] ${key} -> ${url}`);
      } catch(e) {
        console.warn(` ⚠️ [FERTILIZER] ${key}: ${e.message}`);
        cdnData.fertilizers[key] = `${config.urlEndpoint}/krushi_mithra/fertilizers/${f}`;
      }
    }
  }

  cdnData.updatedAt = new Date().toISOString();
  fs.writeFileSync(cdnMapPath, JSON.stringify(cdnData, null, 2), 'utf8');
  console.log(`\n🎉 assets_cdn_map.json successfully updated!`);
}

main();
