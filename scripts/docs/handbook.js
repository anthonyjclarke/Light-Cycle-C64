/* Offline reader controls. All content is already present in the generated HTML. */
const documents = [...document.querySelectorAll('.document')];
const search = document.querySelector('#search');
const searchStatus = document.querySelector('#search-status');
const searchable = documents.map(element => ({ element, text: element.textContent.toLowerCase() }));

function filterDocuments() {
    const words = search.value.toLowerCase().trim().split(/\s+/).filter(Boolean);
    let count = 0;
    for (const { element, text } of searchable) {
        const match = words.every(word => text.includes(word));
        element.hidden = !match;
        if (match) count++;
        document.querySelector(`[data-document="${element.id}"]`).hidden = !match;
    }
    for (const group of document.querySelectorAll('.collection')) {
        group.hidden = ![...group.querySelectorAll('.document')].some(element => !element.hidden);
    }
    document.querySelector('#no-results').hidden = count !== 0;
    if (words.length) for (const group of document.querySelectorAll('.nav-group')) group.open = true;
    markWords(words);
    const places = marks.length ? `, ${marks.length} place${marks.length === 1 ? '' : 's'}; Enter for the next` : '';
    searchStatus.textContent = `${count} of ${documents.length} documents${words.length ? ' match' : ''}${places}`;
    if (marks.length) showMark(0);
}

/* Every place a search word is found gets a <mark>; Enter and Shift+Enter step through them. */
let marks = [];
let current = -1;
function clearMarks() {
    for (const mark of document.querySelectorAll('mark.found')) {
        const parent = mark.parentNode;
        parent.replaceChild(document.createTextNode(mark.textContent), mark);
        parent.normalize();
    }
    marks = []; current = -1;
}
function markWords(words) {
    clearMarks();
    words = words.filter(word => word.length > 1);
    if (!words.length) return;
    const pattern = new RegExp(words.map(word => word.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')).join('|'), 'gi');
    for (const { element } of searchable) {
        if (element.hidden) continue;
        const walker = document.createTreeWalker(element, NodeFilter.SHOW_TEXT, {
            acceptNode: node => node.parentElement.closest('svg, .mermaid, script, style')
                ? NodeFilter.FILTER_REJECT : NodeFilter.FILTER_ACCEPT });
        const nodes = [];
        while (walker.nextNode()) nodes.push(walker.currentNode);
        for (const node of nodes) {
            const text = node.nodeValue;
            pattern.lastIndex = 0;
            if (!pattern.test(text)) continue;
            const pieces = document.createDocumentFragment();
            let at = 0;
            pattern.lastIndex = 0;
            for (let hit; (hit = pattern.exec(text));) {
                pieces.append(text.slice(at, hit.index));
                const mark = document.createElement('mark');
                mark.className = 'found';
                mark.textContent = hit[0];
                pieces.append(mark);
                marks.push(mark);
                at = hit.index + hit[0].length;
            }
            pieces.append(text.slice(at));
            node.parentNode.replaceChild(pieces, node);
        }
    }
}
function showMark(index) {
    marks[current]?.classList.remove('current');
    current = (index + marks.length) % marks.length;
    const mark = marks[current];
    mark.classList.add('current');
    for (let element = mark; element; element = element.parentElement) {
        if (element.tagName === 'DETAILS') element.open = true;
    }
    mark.scrollIntoView({ block: 'center' });
}
let searchTimer;
search.addEventListener('input', () => {
    clearTimeout(searchTimer);
    searchTimer = setTimeout(filterDocuments, 150);
});
search.addEventListener('keydown', event => {
    if (event.key !== 'Enter') return;
    event.preventDefault();
    clearTimeout(searchTimer);
    if (!marks.length) { filterDocuments(); return; }
    showMark(current + (event.shiftKey ? -1 : 1));
    searchStatus.textContent = searchStatus.textContent.replace(/, .*$/, `, place ${current + 1} of ${marks.length}`);
});

function revealHash() {
    const id = decodeURIComponent(location.hash.slice(1));
    const target = document.getElementById(id);
    if (!target) return;
    if (search.value) { search.value = ''; filterDocuments(); }
    for (let element = target; element; element = element.parentElement) {
        if (element.tagName === 'DETAILS') element.open = true;
    }
    target.scrollIntoView();
}
window.addEventListener('hashchange', revealHash);
document.querySelector('nav').addEventListener('click', event => {
    if (event.target.closest('a')?.hash === location.hash) setTimeout(revealHash, 0);
});

const viewer = document.querySelector('#image-viewer');
const sizeButton = document.querySelector('#image-size');
function showImage(image) {
    viewer.querySelector('img').src = image.src;
    viewer.querySelector('img').alt = image.alt;
    viewer.querySelector('img').classList.remove('native-size');
    sizeButton.textContent = 'Full resolution';
    sizeButton.setAttribute('aria-pressed', 'false');
    viewer.querySelector('p').textContent = image.alt;
    viewer.showModal();
}
document.addEventListener('click', event => {
    if (event.target.matches('.zoomable')) showImage(event.target);
});
document.addEventListener('keydown', event => {
    if (event.target.matches('.zoomable') && ['Enter', ' '].includes(event.key)) {
        event.preventDefault(); showImage(event.target);
    }
});
document.querySelector('#close-image').addEventListener('click', () => viewer.close());
sizeButton.addEventListener('click', () => {
    const full = viewer.querySelector('img').classList.toggle('native-size');
    sizeButton.textContent = full ? 'Fit image' : 'Full resolution';
    sizeButton.setAttribute('aria-pressed', String(full));
});
viewer.addEventListener('click', event => { if (event.target === viewer) viewer.close(); });

let printState = [];
window.addEventListener('beforeprint', () => {
    search.value = ''; filterDocuments();
    printState = [...document.querySelectorAll('details')].map(element => [element, element.open]);
    for (const [element] of printState) element.open = true;
    for (const image of document.images) image.loading = 'eager';
});
window.addEventListener('afterprint', () => {
    for (const [element, open] of printState) element.open = open;
});
document.querySelector('#print').addEventListener('click', () => window.print());

async function renderDiagrams() {
    mermaid.initialize({ startOnLoad: false, securityLevel: 'strict', theme: 'base',
        themeVariables: { primaryColor: '#e5f1ee', primaryTextColor: '#173b43', primaryBorderColor: '#51858a', lineColor: '#59818a', fontFamily: 'system-ui, sans-serif' },
        flowchart: { htmlLabels: false, useMaxWidth: true } });
    // Closed historical reports have no measurable width; temporarily open for layout.
    const closed = [...document.querySelectorAll('details.historical:not([open])')];
    for (const element of closed) element.open = true;
    try {
        await mermaid.run({ querySelector: '.mermaid' });
        document.documentElement.dataset.diagrams = 'ready';
    } catch (error) {
        document.documentElement.dataset.diagrams = 'error';
        console.error('Diagram rendering failed:', error);
    } finally {
        for (const element of closed) element.open = false;
        revealHash();
    }
}
renderDiagrams();
