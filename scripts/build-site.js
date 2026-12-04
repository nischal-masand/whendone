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
<meta property="og:type" content="website">
<meta property="og:url" content="https://whendone.vercel.app/">
<meta property="og:title" content="whendone: sleep or shut down when Claude is done">
<meta property="og:description" content="A Claude Code plugin that sleeps or shuts down your Mac or PC once every running task has finished.">
<meta property="og:image" content="https://whendone.vercel.app/og.png">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta property="og:image:alt" content="Sleep or shut down when Claude is done, above design and video prompts that each end in /whendone-sleep or /whendone-shutdown.">
<meta name="twitter:card" content="summary_large_image">
<style>body{margin:0}img{max-width:100%}[hidden]{display:none!important}</style>
</head>
<body>
`;
fs.mkdirSync('site', { recursive: true });
// the icons sit at the site root, where browsers look for them
for (const f of fs.readdirSync('icons')) fs.copyFileSync('icons/' + f, 'site/' + f);
// link-preview crawlers read only <head>, so lift the page's title and description up into it
const lifted = [];
const body = fs.readFileSync('landing.html', 'utf8').replace(/^(<title>.*<\/title>|<meta name="description".*>)\r?\n/gm, (_, tag) => (lifted.push(tag), ''));
if (lifted.length !== 2) throw new Error('landing.html: expected a <title> and a description <meta>');
fs.writeFileSync('site/index.html', head.replace('</head>', lifted.join('\n') + '\n</head>') + body + '\n</body>\n</html>\n');
console.log('Built site/index.html');
