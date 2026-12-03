/**
 * Krushi Mithra - Machinery ImageKit Uploader and Synchronizer
 * 
 * 1. Downloads all 31 machinery images from Catbox to assets/images/machinery/
 * 2. Uploads them to ImageKit in folder /krushi_mithra/machinery
 * 3. Updates machinery_cdn_map.json with ImageKit URLs
 * 4. Updates assets_cdn_map.json with "machinery" mapping
 * 5. Updates lib/data/mock_machinery_data.dart with new ImageKit CDN URLs
 * 6. Syncs CDN URLs to Firebase Firestore under collection 'app_assets', document 'machinery_images'
 * 
 * Usage:
 *   node scripts/upload_machinery_to_imagekit.js
 */

const fs = require('fs');
const path = require('path');
const { execFileSync } = require('child_process');

// 1. Load ImageKit Configuration
const configPath = path.join(__dirname, '..', 'imagekit_config.json');
if (!fs.existsSync(configPath)) {
  console.error('\n❌ ERROR: imagekit_config.json not found in root directory!');
  process.exit(1);
}
const config = JSON.parse(fs.readFileSync(configPath, 'utf8'));

// 2. Load Machinery Map (from backup if available, so all 31 original entries are present)
const backupPath = path.join(__dirname, '..', 'machinery_cdn_map.backup.json');
const mapPath = path.join(__dirname, '..', 'machinery_cdn_map.json');

let sourceMap = {};
if (fs.existsSync(backupPath)) {
  sourceMap = JSON.parse(fs.readFileSync(backupPath, 'utf8').replace(/^\uFEFF/, ''));
} else if (fs.existsSync(mapPath)) {
  sourceMap = JSON.parse(fs.readFileSync(mapPath, 'utf8').replace(/^\uFEFF/, ''));
}

let existingImageKitMap = {};
if (fs.existsSync(mapPath)) {
  existingImageKitMap = JSON.parse(fs.readFileSync(mapPath, 'utf8').replace(/^\uFEFF/, ''));
}

// Ensure local asset directory exists
const targetDir = path.join(__dirname, '..', 'assets', 'images', 'machinery');
if (!fs.existsSync(targetDir)) {
  fs.mkdirSync(targetDir, { recursive: true });
}

// 3. Optional Firebase Admin Initialization
let admin = null;
let db = null;
try {
  admin = require('../functions/node_modules/firebase-admin');
  const serviceAccountPath = path.join(__dirname, '..', 'functions', 'serviceAccountKey.json');
  if (fs.existsSync(serviceAccountPath)) {
    const serviceAccount = JSON.parse(fs.readFileSync(serviceAccountPath, 'utf8'));
    if (!admin.apps.length) {
      admin.initializeApp({
        credential: admin.credential.cert(serviceAccount)
      });
    }
    db = admin.firestore();
    console.log('✅ Firebase Admin connected to project:', serviceAccount.project_id);
  }
} catch (e) {
  console.warn('⚠️  Could not connect to Firebase Admin:', e.message);
}

// 4. Download helper using curl.exe
function downloadFile(url, localPath) {
  if (fs.existsSync(localPath) && fs.statSync(localPath).size > 5000) {
    return true; // Already downloaded
  }
  try {
    execFileSync('curl.exe', ['-4', '-s', '-L', '--max-time', '60', url, '-o', localPath]);
    return fs.existsSync(localPath) && fs.statSync(localPath).size > 1000;
  } catch (err) {
    console.error(`Failed downloading ${url}:`, err.message);
    return false;
  }
}

// 5. Upload helper using curl.exe
function uploadToImageKit(localPath, fileName, folderName) {
  const args = [
    '-X', 'POST',
    'https://upload.imagekit.io/api/v1/files/upload',
    '-u', `${config.privateKey}:`,
    '-F', `file=@${localPath}`,
    '-F', `fileName=${fileName}`,
    '-F', `folder=${folderName}`,
    '-F', 'useUniqueFileName=false',
    '-F', 'overwriteFile=true',
    '--max-time', '120'
  ];

  const stdout = execFileSync('curl.exe', args, { encoding: 'utf8' });
  const data = JSON.parse(stdout);
  if (data.url) {
    return data.url;
  } else {
    throw new Error(`Upload response did not contain URL: ${stdout}`);
  }
}

async function main() {
  console.log('\n🚜 Starting Krushi Mithra Machinery ImageKit Uploader...\n');
  const items = Object.entries(sourceMap);
  console.log(`Found ${items.length} machinery items to process.\n`);

  const updatedImageKitMap = {};
  const catboxToImageKit = {};

  for (let i = 0; i < items.length; i++) {
    const [fileName, catboxUrl] = items[i];
    const localPath = path.join(targetDir, fileName);

    // If already uploaded and exists in ImageKit, reuse URL
    if (existingImageKitMap[fileName] && existingImageKitMap[fileName].includes('imagekit.io')) {
      const existingUrl = existingImageKitMap[fileName];
      updatedImageKitMap[fileName] = existingUrl;
      catboxToImageKit[catboxUrl] = existingUrl;
      console.log(`[${i + 1}/${items.length}] Reusing existing ImageKit URL for ${fileName} -> ${existingUrl}`);
      continue;
    }

    process.stdout.write(`[${i + 1}/${items.length}] Processing ${fileName}... `);

    // Step A: Download locally
    const downloaded = downloadFile(catboxUrl, localPath);
    if (!downloaded) {
      console.log(`❌ Failed to download from ${catboxUrl}`);
      continue;
    }

    // Step B: Upload to ImageKit
    try {
      const cdnUrl = uploadToImageKit(localPath, fileName, '/krushi_mithra/machinery');
      updatedImageKitMap[fileName] = cdnUrl;
      catboxToImageKit[catboxUrl] = cdnUrl;
      console.log(`✅ Uploaded -> ${cdnUrl}`);
    } catch (e) {
      console.log(`❌ Upload failed: ${e.message}`);
    }
  }

  const successCount = Object.keys(updatedImageKitMap).length;
  console.log(`\n🎉 Successfully resolved ${successCount}/${items.length} machinery images in ImageKit!\n`);

  if (successCount === 0) {
    console.error('No images uploaded. Aborting update of config files.');
    return;
  }

  // Backup original map
  const backupPath = path.join(__dirname, '..', 'machinery_cdn_map.backup.json');
  if (!fs.existsSync(backupPath)) {
    fs.writeFileSync(backupPath, JSON.stringify(originalMap, null, 2), 'utf8');
    console.log('💾 Backup created: machinery_cdn_map.backup.json');
  }

  // Update machinery_cdn_map.json
  fs.writeFileSync(mapPath, JSON.stringify(updatedImageKitMap, null, 2), 'utf8');
  console.log('💾 Updated machinery_cdn_map.json with ImageKit CDN URLs');

  // Update assets_cdn_map.json with machinery object
  const assetsCdnMapPath = path.join(__dirname, '..', 'assets_cdn_map.json');
  if (fs.existsSync(assetsCdnMapPath)) {
    try {
      const assetsCdn = JSON.parse(fs.readFileSync(assetsCdnMapPath, 'utf8'));
      assetsCdn.updatedAt = new Date().toISOString();
      const machineryCleanKeys = {};
      for (const [k, v] of Object.entries(updatedImageKitMap)) {
        const key = path.basename(k, path.extname(k));
        machineryCleanKeys[key] = v;
      }
      assetsCdn.machinery = machineryCleanKeys;
      fs.writeFileSync(assetsCdnMapPath, JSON.stringify(assetsCdn, null, 2), 'utf8');
      console.log('💾 Updated assets_cdn_map.json with "machinery" entries');
    } catch (e) {
      console.warn('⚠️  Could not update assets_cdn_map.json:', e.message);
    }
  }

  // Update lib/data/mock_machinery_data.dart
  const mockDataPath = path.join(__dirname, '..', 'lib', 'data', 'mock_machinery_data.dart');
  if (fs.existsSync(mockDataPath)) {
    let mockContent = fs.readFileSync(mockDataPath, 'utf8');
    let replacedCount = 0;
    for (const [catboxUrl, ikUrl] of Object.entries(catboxToImageKit)) {
      if (mockContent.includes(catboxUrl)) {
        mockContent = mockContent.replaceAll(catboxUrl, ikUrl);
        replacedCount++;
      }
    }
    fs.writeFileSync(mockDataPath, mockContent, 'utf8');
    console.log(`📝 Replaced ${replacedCount} unique Catbox URLs with ImageKit CDN URLs in mock_machinery_data.dart`);
  }

  // Sync to Firebase Firestore
  if (db) {
    console.log('\n🔥 Syncing machinery CDN URLs to Firebase Firestore...');
    try {
      const machineryDocData = {};
      for (const [k, v] of Object.entries(updatedImageKitMap)) {
        const key = path.basename(k, path.extname(k));
        machineryDocData[key] = v;
      }
      await db.collection('app_assets').doc('machinery_images').set({
        ...machineryDocData,
        _updatedAt: admin.firestore.FieldValue.serverTimestamp()
      }, { merge: true });
      console.log('✅ Updated Firestore: app_assets/machinery_images');
    } catch (e) {
      console.error('❌ Failed Firestore sync:', e.message);
    }
  }

  console.log('\n✨ COMPLETE! Machinery images are securely stored in ImageKit and integrated into the app!\n');
}

main().catch(err => {
  console.error('\n❌ Fatal error:', err);
  process.exit(1);
});
