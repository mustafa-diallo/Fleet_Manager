"""Produit documentation_technique.pdf à partir de documentation_technique.html.

    pip install playwright && playwright install chromium
    python docs/construire_pdf.py
"""
import os
from pathlib import Path

from playwright.sync_api import sync_playwright

dossier = Path(__file__).resolve().parent
pied = (
    '<div style="width:100%;font:8px sans-serif;color:#64748B;padding:0 18mm;'
    'display:flex;justify-content:space-between"><span>Fleet Manager, documentation '
    'technique</span><span class="pageNumber"></span></div>'
)
with sync_playwright() as p:
    navigateur = p.chromium.launch(executable_path=os.environ.get('CHROME'), args=['--no-sandbox'])
    page = navigateur.new_page()
    page.goto((dossier / 'documentation_technique.html').as_uri())
    page.evaluate('document.fonts.ready')
    page.pdf(
        path=str(dossier / 'documentation_technique.pdf'),
        format='A4',
        print_background=True,
        display_header_footer=True,
        header_template='<span></span>',
        footer_template=pied,
        margin={'top': '18mm', 'bottom': '18mm', 'left': '18mm', 'right': '18mm'},
    )
    navigateur.close()
