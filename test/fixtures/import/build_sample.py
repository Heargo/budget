#!/usr/bin/env python3
"""Builds sample.xlsx, a synthetic workbook shaped like the real import file.

Run: python3 test/fixtures/import/build_sample.py
Standard library only (zipfile + hand-written XML). Synthetic data only.
"""
import os
import zipfile
from xml.sax.saxutils import escape

HERE = os.path.dirname(os.path.abspath(__file__))

EXPENSE_HEAD = [
    'Date et heure', 'Catégorie', 'Compte',
    'Montant dans la devise du compte', 'Devise du compte',
    'Montant de la transaction dans la devise de la transaction',
    'Devise de la transaction', 'Balises', 'Commentaire',
]
TRANSFER_HEAD = [
    'Date et heure', 'Sortantes', 'Entrantes', 'Montant en devise sortante',
    'Devise sortante', 'Montant en devise entrante', 'Devise entrante',
    'Commentaire',
]

# Serial 46352 = 2026-11-26. Row numbers (1-based) are noted for the tests.
EXPENSES = [  # rows 3..9
    (46352, 'Courses', 'Compte courant', 6.48, 'EUR', 'Carrefour '),
    (46330, 'Courses', 'Compte courant', 25.0, 'EUR', 'Marché'),
    (46330, 'Courses', 'Compte courant', 25.0, 'EUR', 'Marché'),
    (46340.5, 'Transport', 'Compte courant', 12.5, 'EUR', ''),
    (46341, 'Loisirs', 'Compte courant', 10.0, 'USD', 'Cinéma'),  # row 7
    (46328, 'Logement', 'Compte courant', 700.0, 'EUR', 'Loyer'),
    (46338, 'Courses', 'Compte courant', 30.1, 'EUR', 'Leclerc'),
    None,  # row 10: entirely blank row (empty inlineStr cells), ignored
    # row 11: EUR account, USD transaction currency: accepted, column D wins
    (46336, 'Voyage', 'Compte courant', 9.0, 'EUR', 'Taxi', 10.0, 'USD'),
    (46337, 'Lecture', 'Compte courant', 19.99, 'EUR', 'Livre'),  # row 12
    (46339, 'Divers', 'Compte courant', 0.29, 'EUR', 'Bonbon'),  # row 13
    # row 14: same account, day and amount as DemoData's tx-09 (already entered)
    (46352, 'Courses', 'Compte courant', 23.4, 'EUR', 'Carrefour City'),
    # rows 15-16: an account the demo does not have
    (46348, 'Courses', 'Principal', 12.0, 'EUR', 'Primeur'),
    (46347, 'Transport', 'Principal', 8.5, 'EUR', 'Péage'),
]
INCOMES = [  # rows 3..4
    (46327, 'Salaire', 'Compte courant', 2000.0, 'EUR', 'Paie'),
    (46350, 'Remboursement', 'Livret', 6.48, 'EUR', ''),
]
TRANSFERS = [  # rows 3..4
    (46335, 'Compte courant', 'Livret', 150.0, 'EUR', 'Épargne'),
    (46345, 'Compte courant', 'Livret', 50.0, 'EUR', ''),
]

shared = []
index = {}


def sst(text):
    if text not in index:
        index[text] = len(shared)
        shared.append(text)
    return index[text]


def col(i):
    return 'ABCDEFGHIJ'[i]


def cell(r, c, value, kind):
    ref = f'{col(c)}{r}'
    if kind == 's':
        return f'<c r="{ref}" t="s"><v>{sst(value)}</v></c>'
    return f'<c r="{ref}"><v>{value}</v></c>'


def sheet(title, head, rows, layout):
    out = []
    out.append(f'<row r="1">{cell(1, 0, title, "s")}</row>')
    out.append('<row r="2">' + ''.join(
        cell(2, i, h, 's') for i, h in enumerate(head)) + '</row>')
    for n, row in enumerate(rows, start=3):
        cells = []
        if row is None:
            cells = [f'<c r="{col(i)}{n}" t="inlineStr"><is><t></t></is></c>'
                     for i in range(len(head))]
        else:
            for i, (kind, v) in enumerate(layout(row)):
                if v is None:
                    continue
                cells.append(cell(n, i, v, kind))
        out.append(f'<row r="{n}">' + ''.join(cells) + '</row>')
    return ('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
            '<worksheet xmlns="http://schemas.openxmlformats.org/'
            'spreadsheetml/2006/main"><sheetData>' + ''.join(out) +
            '</sheetData></worksheet>')


def entry_layout(r):
    date, cat, acc, amount, cur, comment = r[:6]
    tx_amount, tx_cur = (r[6], r[7]) if len(r) > 6 else (amount, cur)
    return [('n', date), ('s', cat), ('s', acc), ('n', amount), ('s', cur),
            ('n', tx_amount), ('s', tx_cur), (None, None), ('s', comment)]


def transfer_layout(r):
    date, out, inn, amount, cur, comment = r
    return [('n', date), ('s', out), ('s', inn), ('n', amount), ('s', cur),
            ('n', amount), ('s', cur), ('s', comment)]


def build_sample():
    global shared, index
    shared, index = [], {}
    # Transferts first on purpose: sheets are found by name, not by position.
    sample_sheets = [
        ('Transferts', sheet('Liste transferts', TRANSFER_HEAD, TRANSFERS,
                             transfer_layout)),
        ('Dépenses', sheet('Liste dépenses', EXPENSE_HEAD, EXPENSES,
                           entry_layout)),
        ('Revenus', sheet('Liste revenus', EXPENSE_HEAD, INCOMES, entry_layout)),
    ]

    return sample_sheets


def write(path, sheets):
    NS = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main'
    RNS = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships'
    PKG = 'http://schemas.openxmlformats.org/package/2006/relationships'
    HDR = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'

    workbook = (HDR + f'<workbook xmlns="{NS}" xmlns:r="{RNS}"><sheets>' + ''.join(
        f'<sheet name="{escape(name)}" sheetId="{i}" r:id="rId{i}"/>'
        for i, (name, _) in enumerate(sheets, start=1)) + '</sheets></workbook>')
    wb_rels = (HDR + f'<Relationships xmlns="{PKG}">' + ''.join(
        f'<Relationship Id="rId{i}" Type="{RNS}/worksheet" '
        f'Target="worksheets/sheet{i}.xml"/>'
        for i in range(1, len(sheets) + 1)) +
        f'<Relationship Id="rId{len(sheets) + 1}" Type="{RNS}/sharedStrings" '
        'Target="sharedStrings.xml"/></Relationships>')
    root_rels = (HDR + f'<Relationships xmlns="{PKG}"><Relationship Id="rId1" '
                 f'Type="{RNS}/officeDocument" Target="xl/workbook.xml"/>'
                 '</Relationships>')
    types = (HDR + '<Types xmlns="http://schemas.openxmlformats.org/package/2006/'
             'content-types"><Default Extension="rels" ContentType="application/'
             'vnd.openxmlformats-package.relationships+xml"/><Default '
             'Extension="xml" ContentType="application/xml"/><Override '
             'PartName="/xl/workbook.xml" ContentType="application/vnd.'
             'openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>' +
             ''.join(f'<Override PartName="/xl/worksheets/sheet{i}.xml" '
                     'ContentType="application/vnd.openxmlformats-officedocument.'
                     'spreadsheetml.worksheet+xml"/>'
                     for i in range(1, len(sheets) + 1)) +
             '<Override PartName="/xl/sharedStrings.xml" ContentType="application/'
             'vnd.openxmlformats-officedocument.spreadsheetml.sharedStrings+xml"/>'
             '</Types>')

    # Sheets are serialised before this point, so `shared` is complete.
    sst_xml = (HDR + f'<sst xmlns="{NS}" count="{len(shared)}" '
               f'uniqueCount="{len(shared)}">' + ''.join(
                   f'<si><t xml:space="preserve">{escape(s)}</t></si>'
                   for s in shared) + '</sst>')

    with zipfile.ZipFile(path, 'w',
                         zipfile.ZIP_DEFLATED) as z:
        z.writestr('[Content_Types].xml', types)
        z.writestr('_rels/.rels', root_rels)
        z.writestr('xl/workbook.xml', workbook)
        z.writestr('xl/_rels/workbook.xml.rels', wb_rels)
        z.writestr('xl/sharedStrings.xml', sst_xml)
        for i, (_, xml) in enumerate(sheets, start=1):
            z.writestr(f'xl/worksheets/sheet{i}.xml', xml)


write(os.path.join(HERE, 'sample.xlsx'), build_sample())

# Valid workbook, but no sheet is named or headed like the import format.
shared.clear()
index.clear()
write(os.path.join(HERE, 'unknown_sheets.xlsx'), [(
    'Feuil1', sheet('Autre', ['Nom', 'Valeur'], [('a', 1.0)],
                    lambda r: [('s', r[0]), ('n', r[1])]))])


# 250 varied expenses (plus a few incomes and transfers) for the id format.
import random

rng = random.Random(42)
cats = ['Courses', 'Transport', 'Loisirs', 'Logement', 'Santé']
many_exp = [(45000 + rng.randrange(1500), rng.choice(cats),
             rng.choice(['Compte courant', 'Livret']),
             round(rng.uniform(0.01, 999.99), 2), 'EUR', f'Achat {n}')
            for n in range(250)]
many_inc = [(45000 + rng.randrange(1500), 'Salaire', 'Compte courant',
             round(rng.uniform(100, 3000), 2), 'EUR', '') for _ in range(20)]
many_tr = [(45000 + rng.randrange(1500), 'Compte courant', 'Livret',
            round(rng.uniform(10, 500), 2), 'EUR', '') for _ in range(20)]
shared.clear()
index.clear()
write(os.path.join(HERE, 'many_rows.xlsx'), [
    ('Dépenses', sheet('Liste dépenses', EXPENSE_HEAD, many_exp,
                       entry_layout)),
    ('Revenus', sheet('Liste revenus', EXPENSE_HEAD, many_inc, entry_layout)),
    ('Transferts', sheet('Liste transferts', TRANSFER_HEAD, many_tr,
                         transfer_layout)),
])
