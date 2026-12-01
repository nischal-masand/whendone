// Builds the Vercel site: landing.html is an artifact page body, so wrap it in a full HTML document.
const fs = require('node:fs');

const head = `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<style>body{margin:0}img{max-width:100%}[hidden]{display:none!important}</style>
</head>
<body>
`;
fs.mkdirSync('site', { recursive: true });
fs.writeFileSync('site/index.html', head + fs.readFileSync('landing.html', 'utf8') + '\n</body>\n</html>\n');
console.log('Built site/index.html');
