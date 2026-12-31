#!/usr/bin/env python3
"""Compile an Interface Builder 3 .xib (archive version 7/8) to a .nib without Xcode.

Those xibs are an XML spelling of the same keyed archive a nib holds, so this
rebuilds the archive and adds the NSIBObjectData root that AppKit loads.

usage: xib2nib.py input.xib output.nib
"""
import base64
import plistlib
import sys
import xml.etree.ElementTree as ET

UID = plistlib.UID
SUPERCLASSES = {
    'NSMutableArray': ['NSArray'],
    'NSMutableDictionary': ['NSDictionary'],
    'NSMutableSet': ['NSSet'],
    'NSMutableString': ['NSString'],
}
CONNECTORS = {
    'IBOutletConnection': 'NSNibOutletConnector',
    'IBActionConnection': 'NSNibControlConnector',
}
# Views whose literal white backgrounds would be unreadable in dark mode
ADAPTIVE = ('NSTableView', 'NSOutlineView', 'NSClipView', 'NSTextViewSharedData')
COLLECTIONS = ('NSArray', 'NSMutableArray', 'NSSet', 'NSMutableSet')
DICTIONARIES = ('NSDictionary', 'NSMutableDictionary')


def b64(text):
    text = ''.join((text or '').split())
    if len(text) % 4 == 1:      # Interface Builder adds a stray character to whole groups
        text = text[:-1]
    return base64.b64decode(text + '=' * (-len(text) % 4))


def yes(text):
    return text.strip() == 'YES'


def text_of(e):
    if e.get('type') == 'base64-UTF8':
        return b64(e.text).decode('utf-8')
    return e.text or ''


class Compiler:
    def __init__(self, path):
        data = ET.parse(path).getroot().find('data')
        self.objects = ['$null']
        self.classes, self.scalars, self.colors, self.done = {}, {}, {}, {}
        self.by_id = {e.get('id'): e for e in data.iter() if e.get('id')}
        doc = {e.get('key'): e for e in data}
        self.roots = [e for e in doc['IBDocument.RootObjects'] if e.tag == 'object']
        self.container = {e.get('key'): e for e in doc['IBDocument.Objects']}
        self.read_records()

    # -- document structure -------------------------------------------------

    def deref(self, e):
        return self.by_id.get(e.get('ref')) if e.tag == 'reference' else e

    def pairs(self, e):
        """Yield (key, element) for any of the xib dictionary spellings."""
        if e.tag == 'dictionary':
            for c in e:
                yield c.get('key'), c
            return
        named = {c.get('key'): c for c in e if c.get('key')}
        if 'dict.sortedKeys' in named:
            keys = [c for c in self.deref(named['dict.sortedKeys']) if not c.get('key')]
            values = [c for c in self.deref(named['dict.values']) if not c.get('key')]
            yield from zip(keys, values)
            return
        i = 0
        while 'NS.key.%d' % i in named:
            yield named['NS.key.%d' % i], named['NS.object.%d' % i]
            i += 1

    def read_records(self):
        self.records, self.connections = [], []
        ordered = next(c for c in self.container['objectRecords'] if c.get('key') == 'orderedObjects')
        for r in ordered:
            if r.get('class') != 'IBObjectRecord':
                continue
            f = {c.get('key'): c for c in r}
            self.records.append((int(f['objectID'].text), self.deref(f['object']), self.deref(f['parent'])))
        for r in self.container['connectionRecords']:
            if r.get('class') != 'IBConnectionRecord':
                continue
            f = {c.get('key'): c for c in r}
            self.connections.append((int(f['connectionID'].text), self.deref(f['connection'])))

        props = {}
        for k, v in self.pairs(self.container['flattenedProperties']):
            props[k if isinstance(k, str) else k.text] = v
        ids = {str(oid): e for oid, e, _ in self.records}
        self.custom_class, self.tooltips, self.visible = {}, [], []
        for key, v in props.items():
            oid, _, name = key.partition('.')
            target = ids.get(oid)
            if target is None:
                continue
            if name == 'CustomClassName':
                self.custom_class[target] = v.text
            elif name == 'NSWindowTemplate.visibleAtLaunch' and v.get('value') == 'YES':
                self.visible.append(target)
            elif name == 'IBAttributePlaceholdersKey':
                for k, attr in self.pairs(v):
                    if (k if isinstance(k, str) else k.text) == 'ToolTip':
                        tip = next(c for c in attr if c.get('key') == 'toolTip')
                        self.tooltips.append((target, text_of(tip)))

    # -- archive writing ----------------------------------------------------

    def add(self, value):
        self.objects.append(value)
        return UID(len(self.objects) - 1)

    def cls(self, name):
        if name not in self.classes:
            chain = [name] + SUPERCLASSES.get(name, []) + ['NSObject']
            self.classes[name] = self.add({'$classname': name, '$classes': chain})
        return self.classes[name]

    def scalar(self, value):
        key = (type(value), value)
        if key not in self.scalars:
            self.scalars[key] = self.add(value)
        return self.scalars[key]

    def make(self, class_name, **fields):
        return self.add(dict(fields, **{'$class': self.cls(class_name)}))

    def array(self, uids, class_name='NSArray'):
        return self.make(class_name, **{'NS.objects': list(uids)})

    def system_color(self, name):
        if name not in self.colors:
            white = self.make('NSColor', NSColorSpace=3, NSWhite=b'1\0')
            self.colors[name] = self.make('NSColor', NSColorSpace=6, NSCatalogName=self.scalar('System'),
                                          NSColorName=self.scalar(name), NSColor=white)
        return self.colors[name]

    def ref(self, e):
        """Encode e as an object and return its UID."""
        if e is None or e.tag == 'nil':
            return UID(0)
        if e.tag == 'reference':
            return self.ref(self.deref(e))
        if e.tag in ('string', 'characters'):
            return self.scalar(text_of(e))
        if e.tag == 'integer':
            return self.scalar(int(e.get('value')))
        if e.tag == 'real':
            return self.scalar(float(e.get('value')))
        if e.tag == 'boolean':
            return self.scalar(yes(e.get('value')))
        if e.tag == 'bytes':
            return self.add(b64(e.text))
        if e.tag not in ('object', 'array', 'dictionary', 'set'):
            raise ValueError('unexpected <%s> as object' % e.tag)
        if e in self.done:
            return self.done[e]

        default = {'array': 'NSArray', 'dictionary': 'NSDictionary', 'set': 'NSSet'}.get(e.tag)
        name = e.get('class') or default
        fields = {}
        uid = self.done[e] = self.add(fields)   # registered first: the graph is cyclic

        if name in COLLECTIONS:
            fields['NS.objects'] = [self.ref(c) for c in e if not c.get('key')]
        elif name in DICTIONARIES:
            items = list(self.pairs(e))
            fields['NS.keys'] = [self.scalar(k) if isinstance(k, str) else self.ref(k) for k, _ in items]
            fields['NS.objects'] = [self.ref(v) for _, v in items]
        elif name in ('NSString', 'NSMutableString'):
            fields['NS.string'] = ''.join(text_of(c) for c in e if c.get('key') == 'NS.bytes')
        elif name in ('NSData', 'NSMutableData'):
            fields['NS.data'] = b''.join(b64(c.text) for c in e if c.get('key') == 'NS.bytes')
        else:
            for c in e:
                if c.get('key') is None:
                    raise ValueError('unkeyed <%s> in %s' % (c.tag, name))
                if (name in ADAPTIVE and c.get('key') in ('NSBackgroundColor', 'NSBGColor')
                        and not any(x.get('key') == 'NSCatalogName' for x in self.deref(c))):
                    fields[c.get('key')] = self.system_color('controlBackgroundColor')
                else:
                    fields[c.get('key')] = self.value(c)
            if e in self.custom_class and name not in ('NSCustomObject', 'NSCustomView'):
                fields['NSOriginalClassName'] = self.scalar(name)
                fields['NSClassName'] = self.scalar(self.custom_class[e])
                name = 'NSClassSwapper'
        fields['$class'] = self.cls(name)
        return uid

    def value(self, e):
        """Encode e as a field: C scalars inline, everything else by reference."""
        if e.tag == 'int':
            return int(e.text)
        if e.tag in ('double', 'float'):
            return float(e.text)
        if e.tag == 'bool':
            return yes(e.text)
        if e.tag == 'bytes':
            return b64(e.text)
        return self.ref(e)

    def compile(self):
        # Interface Builder always lists File's Owner, First Responder, Application first.
        owner, responder = self.roots[0], self.roots[1]
        root = {}
        top = self.add(root)
        owner_uid = self.ref(owner)

        def endpoint(e):
            return UID(0) if e is responder else self.ref(e)

        root_array = next(e for oid, e, _ in self.records if oid == 0)
        keys, values, oids = [], [], [(owner_uid, 1)]
        for oid, e, parent in self.records:
            if oid == 0 or e is None or e in (owner, responder):    # 0 is the root array
                continue
            uid = self.ref(e)
            keys.append(uid)
            nested = parent is not None and parent is not root_array
            values.append(self.ref(parent) if nested else owner_uid)
            oids.append((uid, oid))

        connectors = []
        for cid, c in self.connections:
            f = {x.get('key'): x for x in c}
            kind = c.get('class')
            if kind == 'IBBindingConnection':
                uid = self.ref(f['connector'])
            else:
                source, destination = endpoint(self.deref(f['source'])), endpoint(self.deref(f['destination']))
                if kind == 'IBActionConnection':    # the nib stores sender -> target
                    source, destination = destination, source
                uid = self.make(CONNECTORS[kind], NSSource=source, NSDestination=destination,
                                NSLabel=self.ref(f['label']))
            connectors.append(uid)
            oids.append((uid, cid))
        for target, tip in self.tooltips:
            uid = self.make('NSIBHelpConnector', NSDestination=self.ref(target), NSFile=self.scalar('NSToolTipHelpKey'), NSMarker=self.scalar(tip))
            connectors.append(uid)

        empty = lambda: self.array([])
        root.update({
            '$class': self.cls('NSIBObjectData'),
            'NSRoot': owner_uid,
            'NSFramework': self.scalar('IBCocoaFramework'),
            'NSFontManager': UID(0),
            'NSNextOid': max(o for _, o in oids) + 1,
            'NSVisibleWindows': self.array([self.ref(w) for w in self.visible], 'NSMutableSet'),
            'NSConnections': self.array(connectors, 'NSMutableArray'),
            'NSObjectsKeys': self.array(keys),
            'NSObjectsValues': self.array(values),
            'NSOidsKeys': self.array(u for u, _ in oids),
            'NSOidsValues': self.array(self.scalar(o) for _, o in oids),
            'NSNamesKeys': empty(),
            'NSNamesValues': empty(),
            'NSClassesKeys': empty(),
            'NSClassesValues': empty(),
            'NSAccessibilityConnectors': self.array([], 'NSMutableArray'),
            'NSAccessibilityOidsKeys': empty(),
            'NSAccessibilityOidsValues': empty(),
        })
        return {'$archiver': 'NSKeyedArchiver', '$version': 100000,
                '$top': {'IB.objectdata': top}, '$objects': self.objects}


if __name__ == '__main__':
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    nib = Compiler(sys.argv[1]).compile()
    with open(sys.argv[2], 'wb') as f:
        plistlib.dump(nib, f, fmt=plistlib.FMT_BINARY)
