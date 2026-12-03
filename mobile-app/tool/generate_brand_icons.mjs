import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import sharp from 'sharp';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(__dirname, '..');
const svg = fs.readFileSync(
  path.resolve(root, '../frontend/public/favicon.svg'),
);

async function writePng(out, size) {
  const abs = path.resolve(root, out);
  fs.mkdirSync(path.dirname(abs), { recursive: true });
  await sharp(svg).resize(size, size).png().toFile(abs);
  console.log('wrote', out, size);
}

const android = {
  'mipmap-mdpi': 48,
  'mipmap-hdpi': 72,
  'mipmap-xhdpi': 96,
  'mipmap-xxhdpi': 144,
  'mipmap-xxxhdpi': 192,
};

const iosSizes = [
  ['Icon-App-20x20@1x.png', 20],
  ['Icon-App-20x20@2x.png', 40],
  ['Icon-App-20x20@3x.png', 60],
  ['Icon-App-29x29@1x.png', 29],
  ['Icon-App-29x29@2x.png', 58],
  ['Icon-App-29x29@3x.png', 87],
  ['Icon-App-40x40@1x.png', 40],
  ['Icon-App-40x40@2x.png', 80],
  ['Icon-App-40x40@3x.png', 120],
  ['Icon-App-60x60@2x.png', 120],
  ['Icon-App-60x60@3x.png', 180],
  ['Icon-App-76x76@1x.png', 76],
  ['Icon-App-76x76@2x.png', 152],
  ['Icon-App-83.5x83.5@2x.png', 167],
  ['Icon-App-1024x1024@1x.png', 1024],
];

await writePng('assets/brand/gigkaro_mark.png', 192);

for (const [dir, size] of Object.entries(android)) {
  await writePng(`android/app/src/main/res/${dir}/ic_launcher.png`, size);
}

const iosDir = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
for (const [name, size] of iosSizes) {
  await writePng(path.join(iosDir, name), size);
}

const launchDir = 'ios/Runner/Assets.xcassets/LaunchImage.imageset';
for (const [name, size] of [
  ['LaunchImage.png', 168],
  ['LaunchImage@2x.png', 336],
  ['LaunchImage@3x.png', 504],
]) {
  await writePng(path.join(launchDir, name), size);
}

console.log('done');
