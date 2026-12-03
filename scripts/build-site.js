// Builds the Vercel site: landing.html is an artifact page body, so wrap it in a full HTML document.
const fs = require('node:fs');

const head = `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<link rel="icon" href="/favicon.svg" type="image/svg+xml">
<link rel="icon" href="/favicon-32.png" type="image/png" sizes="32x32">
<link rel="apple-touch-icon" href="/apple-touch-icon.png">
<style>body{margin:0}img{max-width:100%}[hidden]{display:none!important}</style>
</head>
<body>
`;
fs.mkdirSync('site', { recursive: true });
// the icons sit at the site root, where browsers look for them
for (const f of fs.readdirSync('icons')) fs.copyFileSync('icons/' + f, 'site/' + f);
fs.writeFileSync('site/index.html', head + fs.readFileSync('landing.html', 'utf8') + '\n</body>\n</html>\n');
console.log('Built site/index.html');
