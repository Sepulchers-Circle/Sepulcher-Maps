"""Linux desktop UI. Uses GTK 3 through ctypes, no pip dependencies."""
import ctypes as C
import ctypes.util
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import threading

TITLE = 'Sepulchers Circle - Update Companion'
VERSION = '0.4.3'
APP_ID = 'sepulchers-circle-update-companion'
ICON = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128"><defs><linearGradient id="bg" x2="0" y2="1"><stop stop-color="#364044"/><stop offset="1" stop-color="#151b1e"/></linearGradient></defs><rect x="5" y="5" width="118" height="118" rx="27" fill="url(#bg)" stroke="#c7a66b" stroke-width="5"/><circle cx="64" cy="64" r="39" fill="#20272a" stroke="#b6955d" stroke-width="4"/><path d="M64 17v12m0 70v12M17 64h12m70 0h12" stroke="#e0c38d" stroke-width="4" stroke-linecap="round"/><path d="M40 88L55 55 88 40 73 73Z" fill="#c9a96f" stroke="#ead2a3" stroke-width="2"/><path d="M55 55L88 40 73 73 64 64Z" fill="#92cb79"/><circle cx="64" cy="64" r="5" fill="#242a2c"/></svg>"""

def icon_path():
    p = Path(os.environ.get('XDG_DATA_HOME') or Path.home()/'.local/share')/'icons/hicolor/scalable/apps'/f'{APP_ID}.svg'
    p.parent.mkdir(parents=True, exist_ok=True)
    if not p.exists() or p.read_text() != ICON:
        p.write_text(ICON)
    return p

def companion_action(apply=False):
    p = subprocess.run([ENGINE, '--companion-update' if apply else '--companion-check'], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors='replace')
    return p.returncode, p.stdout

ENGINE = os.path.abspath(sys.argv[1])
CFG = Path(os.environ.get('XDG_CONFIG_HOME') or Path.home()/'.config')/'SepulchersCircle'/'update-companion.json'


def config():
    try:
        v = json.loads(CFG.read_text())
        return v if isinstance(v, dict) else {}
    except (OSError, ValueError):
        return {}


def valid_path(value):
    p = Path(value).expanduser()
    if p.name.lower() == 'addons' and p.parent.name.lower() == 'interface' and p.is_dir():
        return str(p.resolve())
    # Also accept the game root in the chooser.
    for sub in ('Interface/AddOns', 'Interface/Addons', '_forever_/Interface/AddOns'):
        q = p/sub
        if q.is_dir():
            return str(q.resolve())
    raise ValueError('Choose the existing WoW Forever Interface/AddOns folder, or its game folder.')


def installed(path):
    try:
        return re.search(r'^## Version:\s*(.+)$', (Path(path)/'SepulcherMaps/SepulcherMaps.toc').read_text(), re.M)[1].strip()
    except (OSError, TypeError, UnicodeError):
        return 'Not installed'


def execute(path, channel, apply):
    args = [ENGINE, '--addons', path, '--channel', channel, '--no-pause']
    if not apply:
        args.append('--check')
    p = subprocess.run(args, input='y\n' if apply else '', stdout=subprocess.PIPE,
                       stderr=subprocess.STDOUT, text=True, errors='replace')
    return p.returncode, p.stdout


def result_text(code, output):
    if code:
        return 'Some checks or updates failed; see activity', 'See activity'
    updates = len(re.findall(r'^Update available\.', output, re.M))
    installs = len(re.findall(r'^Installed \S+', output, re.M))
    if installs:
        return f'{installs} addon(s) updated', '0 pending from this run'
    if updates:
        return 'Updates available', str(updates)
    return 'Check complete — see per-addon activity', '0 found'


def kdialog_fallback():
    """Fully graphical KDE fallback when GTK 3 is unavailable."""
    k = shutil.which('kdialog')
    if not k:
        return False
    def dialog(*args):
        return subprocess.run([k, '--title', TITLE, *args], capture_output=True, text=True)
    c = config()
    path = c.get('addons', '')
    channel = c.get('channel', 'development')
    state = 'Ready'
    # Same one-shot launch behavior as GTK. No automatic repeat or install.
    try:
        if path:
            path = valid_path(path)
            code, out = execute(path, channel, False)
            state, latest = result_text(code, out)
            state += '\nAddon updates: ' + latest
    except (OSError, ValueError):
        state = 'Choose a valid game folder, then check for updates.'
    try:
        code, out = companion_action()
        m = re.search(r'^Companion version: (.+)$', out, re.M)
        state += '\nCompanion: ' + ('check failed' if code else ('v'+m[1] if m else 'no release published'))
    except OSError:
        state += '\nCompanion check failed'
    while True:
        result = dialog('--menu', f'Sepulcher Maps\nInstalled: {installed(path) if path else "Not configured"}\nChannel: {channel}\n{state}',
                        'folder', 'Choose WoW Forever folder', 'check', 'Check for updates', 'install', 'Install / update',
                        'channel', 'Change release channel', 'companion', 'Check / update companion', 'exit', 'Exit')
        if result.returncode:
            return True
        action = result.stdout.strip()
        if action == 'exit':
            return True
        if action == 'companion':
            code,out=companion_action()
            if not code and 'Companion update available.' in out and not dialog('--yesno',out+'\nInstall and restart?').returncode:
                code,out=companion_action(True)
                if not code and 'Companion updated.' in out:
                    subprocess.Popen([ENGINE,'--gui'],start_new_session=True); return True
            dialog('--error' if code else '--msgbox',out); continue
        if action == 'folder' or not path:
            r = dialog('--getexistingdirectory', path or str(Path.home()))
            if r.returncode:
                continue
            try:
                path = valid_path(r.stdout.strip())
            except ValueError as e:
                dialog('--error', str(e)); continue
        if action == 'channel':
            r = dialog('--menu', 'Choose release channel', 'development', 'Development (alpha / beta / stable)', 'stable', 'Stable only')
            if not r.returncode:
                channel = r.stdout.strip()
        if action == 'install' and dialog('--yesno', 'Close WoW completely first. Install all available managed addon updates now?').returncode:
            continue
        if action in ('folder', 'channel'):
            state = 'Settings selected — choose Check for updates.'
        if action in ('check', 'install'):
            try:
                code, out = execute(valid_path(path), channel, action == 'install')
                state, latest = result_text(code, out)
                dialog('--error' if code else '--msgbox', f'{state}\nAvailable: {latest}\n\n{out}')
            except (OSError, ValueError) as e:
                dialog('--error', str(e))


P = C.c_void_p
I = C.c_int
U = C.c_uint
S = C.c_char_p
B = C.c_int

def load(lib):
    found = ctypes.util.find_library(lib)
    return C.CDLL(found or {'gtk-3':'libgtk-3.so.0', 'gobject-2.0':'libgobject-2.0.so.0', 'glib-2.0':'libglib-2.0.so.0'}[lib])


def desktop():
    gtk, gobj, glib = (load(x) for x in ('gtk-3','gobject-2.0','glib-2.0'))
    def bind(lib, name, result, *args):
        f = getattr(lib, name); f.restype = result; f.argtypes = args; return f
    def g(name, result, *args): return bind(gtk, 'gtk_'+name, result, *args)
    def s(t): return str(t).encode('utf-8')
    bind(glib,'g_set_prgname',None,S)(s(APP_ID))
    if not g('init_check', B, P, P)(None, None):
        raise RuntimeError('GTK could not connect to a graphical session')
    window = g('window_new',P,I)(0)
    g('window_set_wmclass',None,P,S,S)(window,s(APP_ID),s(APP_ID))
    g('window_set_title',None,P,S)(window,s(TITLE))
    g('window_set_default_size',None,P,I,I)(window,760,760)
    g('widget_set_size_request',None,P,I,I)(window,540,480)
    g('window_set_position',None,P,I)(window,1)
    boxnew = g('box_new',P,I,I); pack = g('box_pack_start',None,P,P,B,B,U)
    add = g('container_add',None,P,P); border = g('container_set_border_width',None,P,U)
    labelnew = g('label_new',P,S); labelset = g('label_set_text',None,P,S)
    align = g('label_set_xalign',None,P,C.c_float)
    name = g('widget_set_name',None,P,S)
    markup = g('label_set_markup',None,P,S)
    sensitive = g('widget_set_sensitive',None,P,B)
    showall = g('widget_show_all',None,P)
    destroy = g('widget_destroy',None,P)
    combo_new = g('combo_box_text_new',P); combo_append = g('combo_box_text_append_text',None,P,S)
    combo_set = g('combo_box_set_active',None,P,I); combo_get = g('combo_box_get_active',I,P)
    entry_new = g('entry_new',P); entry_get = g('entry_get_text',S,P); entry_set = g('entry_set_text',None,P,S)
    buttonnew = g('button_new_with_label',P,S)
    toggled = g('toggle_button_get_active',B,P)
    spinner_start = g('spinner_start',None,P); spinner_stop = g('spinner_stop',None,P)
    connect = bind(gobj,'g_signal_connect_data',C.c_ulong,P,S,P,P,P,I)
    idle = bind(glib,'g_idle_add',U,P,P); timeout = bind(glib,'g_timeout_add_seconds',U,U,P,P)
    callbacks = []
    def on(widget, event, fn, returns=False):
        # delete-event has an extra GdkEvent* argument.
        typ = C.CFUNCTYPE(B if returns else None, P, P, P) if event == 'delete-event' else C.CFUNCTYPE(None,P,P)
        cb = typ(fn); callbacks.append(cb); connect(widget,s(event),C.cast(cb,P),None,None,0)
    def later(fn):
        typ = C.CFUNCTYPE(B,P)
        def invoke(_): fn(); return 0
        cb = typ(invoke); callbacks.append(cb); idle(C.cast(cb,P),None)
    def label(text, ident=None):
        w = labelnew(s(text)); align(w,0)
        if ident: name(w,s(ident))
        return w
    def btn(text, parent, ident=None):
        w = buttonnew(s(text)); pack(parent,w,0,0,0)
        if ident: name(w,s(ident))
        return w
    outer = g('scrolled_window_new',P,P,P)(None,None); add(window,outer)
    g('scrolled_window_set_policy',None,P,I,I)(outer,2,1)
    root = boxnew(1,10); border(root,24); add(outer,root)
    header=boxnew(0,15); pack(root,header,0,0,0)
    try:
        ip=icon_path()
        g('window_set_icon_name',None,P,S)(window,s(APP_ID))
        g('window_set_icon_from_file',B,P,S,P)(window,s(ip),None)
        pixlib=C.CDLL('libgdk_pixbuf-2.0.so.0')
        pix=bind(pixlib,'gdk_pixbuf_new_from_file_at_scale',P,S,I,I,B,P)(s(ip),64,64,1,None)
        if pix:
            image=g('image_new_from_pixbuf',P,P)(pix); pack(header,image,0,0,0)
            bind(gobj,'g_object_unref',None,P)(pix)
    except (OSError,ValueError): pass
    titles=boxnew(1,2); pack(header,titles,1,1,0)
    for t,n in [('SEPULCHERS CIRCLE','eyebrow'),('Update Companion','headline'),('Addon suite  •  Release manager','muted')]:
        pack(titles,label(t,n),0,0,0)
    pack(root,g('separator_new',P,I)(0),0,0,4)
    pack(root,label('WoW Forever installation','section'),0,0,0)
    row = boxnew(0,8); pack(root,row,0,0,0)
    pathentry = entry_new(); pack(row,pathentry,1,1,0)
    g('entry_set_placeholder_text',None,P,S)(pathentry,s('Select your Interface/AddOns folder'))
    browse = btn('Browse…',row)
    pack(root,label('Addon release channel','section'),0,0,0)
    row = boxnew(0,18); pack(root,row,0,0,0)
    development=g('radio_button_new_with_label',P,P,S)(None,s('Development'))
    stable=g('radio_button_new_with_label_from_widget',P,P,S)(development,s('Stable only'))
    pack(row,development,0,0,0); pack(row,stable,0,0,0)
    pack(root,label('Development includes alpha and beta builds.','muted'),0,0,0)
    c = config(); entry_set(pathentry,s(c.get('addons','')))
    g('toggle_button_set_active',None,P,B)(stable if c.get('channel')=='stable' else development,1)
    pack(root,label('Managed addons','section'),0,0,0)
    cards = boxnew(0,14); pack(root,cards,0,0,4)
    values = []
    for title in ('MAPS INSTALLED','ADDON UPDATES'):
        card = boxnew(1,5); name(card,s('version_card')); pack(cards,card,1,1,0)
        pack(card,label(title,'eyebrow'),0,0,0)
        v = label('—','version'); pack(card,v,0,0,0); values.append(v)
    controls = boxnew(0,8); pack(root,controls,0,0,0)
    check = btn('Check for updates',controls)
    install = btn('Update all',controls,'primary')
    spin = g('spinner_new',P)(); pack(controls,spin,0,0,0)
    state = label('Choose your game folder to get started.','muted'); pack(root,state,0,0,0)
    pack(root,g('separator_new',P,I)(0),0,0,4)
    pack(root,label('Update Companion','section'),0,0,0)
    companion_state=label('Installed: v'+VERSION+'  •  Available: not checked','muted'); pack(root,companion_state,0,0,0)
    companion_row=boxnew(0,8); pack(root,companion_row,0,0,0)
    cc=btn('Check companion',companion_row); cu=btn('Update companion',companion_row,'primary'); sensitive(cu,0)
    scroll = g('scrolled_window_new',P,P,P)(None,None); pack(root,scroll,1,1,0)
    g('widget_set_size_request',None,P,I,I)(scroll,-1,108)
    g('scrolled_window_set_policy',None,P,I,I)(scroll,1,1)
    view = g('text_view_new',P)(); name(view,s('activity')); add(scroll,view)
    g('text_view_set_editable',None,P,B)(view,0); g('text_view_set_cursor_visible',None,P,B)(view,0)
    g('text_view_set_wrap_mode',None,P,I)(view,2)
    buf = g('text_view_get_buffer',P,P)(view); textset = g('text_buffer_set_text',None,P,S,I)
    textset(buf,s('Activity log. No files are replaced until you confirm an installation.'),-1)
    foot = boxnew(0,8); pack(root,foot,0,0,0)
    pack(foot,label('v0.4.3  ·  No background service','muted'),1,1,0)
    shortcut = btn('Add app-menu shortcut',foot)
    # GTK theme stylesheet; preserves native controls and keyboard navigation.
    css = g('css_provider_new',P)()
    style = b'''window, dialog, messagedialog {background:#202326;color:#e9e6df;} label {color:#e9e6df;} #headline {font-size:27px;font-weight:700;} #eyebrow {font-size:11px;font-weight:700;letter-spacing:1px;color:#d8b576;} #muted {color:#b9bdc1;} #section {font-weight:700;} #version_card {background:#2c3034;border:1px solid #41464a;border-radius:7px;padding:12px;} #version {font-size:18px;font-weight:700;} button {background-image:none;background-color:#34393e;color:#e9e6df;border:1px solid #525960;box-shadow:none;text-shadow:none;} button:hover {background-color:#42494f;} button:disabled {opacity:.5;} entry {background:#171a1d;color:#e9e6df;border-color:#525960;box-shadow:none;} #primary {background-image:none;background-color:#a67c36;color:#fff;border-color:#c8a35e;font-weight:700;} #primary:hover {background-color:#bb9047;} #primary:disabled {opacity:.5;} #activity text {background:#171a1d;color:#c3c8cd;} #activity {font-family:monospace;font-size:11px;padding:8px;}'''
    g('css_provider_load_from_data',B,P,S,C.c_ssize_t,P)(css,style,-1,None)
    screen = g('widget_get_screen',P,P)(window); g('style_context_add_provider_for_screen',None,P,P,U)(screen,css,600)
    busy = False; companion_available=False; startup_companion_pending=False
    def message(text, confirm=False):
        # Fixed format string prevents interpreting any user path as printf format.
        f = gtk.gtk_message_dialog_new; f.restype=P; f.argtypes=[P,I,I,I,S]
        d=f(window,3,2 if confirm else 0,4 if confirm else 1,b'%s',s(text))
        r=g('dialog_run',I,P)(d); destroy(d); return r == -8 if confirm else True
    def getpath(): return entry_get(pathentry).decode('utf-8','replace').strip()
    def refresh():
        try: labelset(values[0],s(installed(valid_path(getpath()))))
        except ValueError: labelset(values[0],s('Not configured'))
    def finish(code,out,path):
        nonlocal busy,startup_companion_pending
        busy=False; spinner_stop(spin)
        for w in (pathentry,browse,development,stable,check,install,cc,cu): sensitive(w,1)
        sensitive(cu,companion_available)
        status,latest=result_text(code,out); labelset(state,s(status)); labelset(values[1],s(latest)); textset(buf,s(out or status),-1); refresh()
        if startup_companion_pending:
            startup_companion_pending=False; later(lambda:companion_begin())
    def begin(apply=False,quiet=False):
        nonlocal busy
        if busy: return
        try: path=valid_path(getpath())
        except ValueError as e:
            if not quiet: message(str(e))
            return
        if apply and not message('Close WoW completely before installing.\n\nInstall available updates for all managed installed addons?',True): return
        entry_set(pathentry,s(path)); busy=True; spinner_start(spin)
        for w in (pathentry,browse,development,stable,check,install,cc,cu): sensitive(w,0)
        labelset(state,s('Installing update…' if apply else 'Checking GitHub…'))
        selected='stable' if toggled(stable) else 'development'
        def work():
            try: code,out=execute(path,selected,apply)
            except Exception as e: code,out=1,str(e)
            later(lambda:finish(code,out,path))
        threading.Thread(target=work,daemon=True).start()
    def companion_begin(apply=False):
        nonlocal busy
        if busy: return
        if apply and not message('Install the latest verified companion release and restart this application? Your addon and settings will be preserved.',True): return
        busy=True; spinner_start(spin)
        for w in (pathentry,browse,development,stable,check,install,cc,cu): sensitive(w,0)
        labelset(companion_state,s('Downloading companion…' if apply else 'Checking companion releases…'))
        def complete(code,out):
            nonlocal busy,companion_available
            busy=False; spinner_stop(spin)
            for w in (pathentry,browse,development,stable,check,install,cc): sensitive(w,1)
            companion_available=not code and 'Companion update available.' in out
            sensitive(cu,companion_available)
            m=re.search(r'^Companion version: (.+)$',out,re.M)
            desc='Check failed' if code else ('v'+m[1] if m else 'No release published')
            labelset(companion_state,s('Installed: v'+VERSION+'  •  Available: '+desc)); textset(buf,s(out),-1)
            if not code and 'Companion updated. Restart to apply.' in out:
                try:
                    subprocess.Popen([ENGINE,'--gui'],start_new_session=True)
                    destroy(window)
                except OSError as e: message('Update installed. Reopen the application manually: '+str(e))
        def work():
            try: code,out=companion_action(apply)
            except Exception as e: code,out=1,str(e)
            later(lambda:complete(code,out))
        threading.Thread(target=work,daemon=True).start()
    def choose(*_):
        k=shutil.which('kdialog')
        if k:
            r=subprocess.run([k,'--title','Choose WoW Forever folder','--getexistingdirectory',getpath() or str(Path.home())],capture_output=True,text=True)
            p=r.stdout.strip() if r.returncode==0 else ''
        else:
            f=gtk.gtk_file_chooser_dialog_new; f.restype=P; f.argtypes=[S,P,I,S,I,S,I,P]
            d=f(b'Choose WoW Forever folder',window,2,b'Cancel',-6,b'Select',-3,None)
            g('file_chooser_set_current_folder',B,P,S)(d,s(getpath() or Path.home()))
            p=''
            if g('dialog_run',I,P)(d)==-3:
                ptr=g('file_chooser_get_filename',P,P)(d)
                if ptr: p=os.fsdecode(C.string_at(ptr)); bind(glib,'g_free',None,P)(ptr)
            destroy(d)
        if p:
            try:
                entry_set(pathentry,s(valid_path(p))); refresh()
                labelset(state,s('Folder selected — click Check for updates.')); labelset(values[1],s('—'))
            except ValueError as e: message(str(e))
    def add_shortcut(*_):
        try:
            target=Path(os.environ.get('XDG_DATA_HOME') or Path.home()/'.local/share')/'applications'/'sepulchers-circle-update-companion.desktop'
            target.parent.mkdir(parents=True,exist_ok=True)
            if '\n' in ENGINE or '\r' in ENGINE: raise ValueError('Unsupported executable path')
            escaped=ENGINE.replace('\\','\\\\').replace('"','\\"').replace('`','\\`').replace('$','\\$').replace('%','%%')
            # Desktop entry escaping is a separate layer from Exec quoting.
            escaped=escaped.replace('\\','\\\\')
            ip=icon_path()
            target.write_text('[Desktop Entry]\nType=Application\nName='+TITLE+'\nExec="'+escaped+'"\nIcon='+str(ip)+'\nStartupWMClass=sepulchers-circle-update-companion\nTerminal=false\nCategories=Game;Utility;\n')
            message('Application shortcut added. Keep this executable in its current folder.')
        except (OSError,ValueError) as e: message(str(e))
    def close(*_):
        if busy:
            message('An operation is in progress. Please allow it to finish before closing.'); return 1
        return 0
    on(window,'delete-event',close,True); on(window,'destroy',lambda *_:g('main_quit',None)())
    on(browse,'clicked',choose); on(check,'clicked',lambda *_:begin()); on(install,'clicked',lambda *_:begin(True)); on(shortcut,'clicked',add_shortcut)
    on(pathentry,'changed',lambda *_:refresh()); on(stable,'toggled',lambda *_:labelset(values[1],s('—')))
    on(cc,'clicked',lambda *_:companion_begin()); on(cu,'clicked',lambda *_:companion_begin(True))
    refresh(); showall(window)
    if os.environ.get('SC_GUI_SMOKE_TEST') == '1':
        # For automated Xvfb tests only.
        cb=C.CFUNCTYPE(B,P)(lambda _: (destroy(window),0)[1]); callbacks.append(cb); timeout(1,C.cast(cb,P),None)
    elif getpath():
        try: valid_path(getpath()); startup_companion_pending=True; later(lambda:begin(quiet=True))
        except ValueError: later(lambda:companion_begin())
    else: later(lambda:companion_begin())
    g('main',None)()


if __name__ == '__main__':
    try:
        desktop()
    except (OSError, RuntimeError) as e:
        if not kdialog_fallback():
            print(f'{TITLE}: {e}. Install gtk3 or kdialog.',file=sys.stderr); sys.exit(1)
, out, re.M)
        state += '\nCompanion: ' + ('check failed' if code else ('v'+m[1] if m else 'no release published'))
    except OSError:
        state += '\nCompanion check failed'
    while True:
        result = dialog('--menu', f'Sepulcher Maps\nInstalled: {installed(path) if path else "Not configured"}\nChannel: {channel}\n{state}',
                        'folder', 'Choose WoW Forever folder', 'check', 'Check for updates', 'install', 'Install / update',
                        'channel', 'Change release channel', 'companion', 'Check / update companion', 'exit', 'Exit')
        if result.returncode:
            return True
        action = result.stdout.strip()
        if action == 'exit':
            return True
        if action == 'companion':
            code,out=companion_action()
            if not code and 'Companion update available.' in out and not dialog('--yesno',out+'\nInstall and restart?').returncode:
                code,out=companion_action(True)
                if not code and 'Companion updated.' in out:
                    subprocess.Popen([ENGINE,'--gui'],start_new_session=True); return True
            dialog('--error' if code else '--msgbox',out); continue
        if action == 'folder' or not path:
            r = dialog('--getexistingdirectory', path or str(Path.home()))
            if r.returncode:
                continue
            try:
                path = valid_path(r.stdout.strip())
            except ValueError as e:
                dialog('--error', str(e)); continue
        if action == 'channel':
            r = dialog('--menu', 'Choose release channel', 'development', 'Development (alpha / beta / stable)', 'stable', 'Stable only')
            if not r.returncode:
                channel = r.stdout.strip()
        if action == 'install' and dialog('--yesno', 'Close WoW completely first. Install all available managed addon updates now?').returncode:
            continue
        if action in ('check', 'install', 'folder', 'channel'):
            try:
                code, out = execute(valid_path(path), channel, action == 'install')
                state, latest = result_text(code, out)
                dialog('--error' if code else '--msgbox', f'{state}\nAvailable: {latest}\n\n{out}')
            except (OSError, ValueError) as e:
                dialog('--error', str(e))


P = C.c_void_p
I = C.c_int
U = C.c_uint
S = C.c_char_p
B = C.c_int

def load(lib):
    found = ctypes.util.find_library(lib)
    return C.CDLL(found or {'gtk-3':'libgtk-3.so.0', 'gobject-2.0':'libgobject-2.0.so.0', 'glib-2.0':'libglib-2.0.so.0'}[lib])


def desktop():
    gtk, gobj, glib = (load(x) for x in ('gtk-3','gobject-2.0','glib-2.0'))
    def bind(lib, name, result, *args):
        f = getattr(lib, name); f.restype = result; f.argtypes = args; return f
    def g(name, result, *args): return bind(gtk, 'gtk_'+name, result, *args)
    def s(t): return str(t).encode('utf-8')
    bind(glib,'g_set_prgname',None,S)(s(APP_ID))
    if not g('init_check', B, P, P)(None, None):
        raise RuntimeError('GTK could not connect to a graphical session')
    window = g('window_new',P,I)(0)
    g('window_set_wmclass',None,P,S,S)(window,s(APP_ID),s(APP_ID))
    g('window_set_title',None,P,S)(window,s(TITLE))
    g('window_set_default_size',None,P,I,I)(window,760,760)
    g('widget_set_size_request',None,P,I,I)(window,540,480)
    g('window_set_position',None,P,I)(window,1)
    boxnew = g('box_new',P,I,I); pack = g('box_pack_start',None,P,P,B,B,U)
    add = g('container_add',None,P,P); border = g('container_set_border_width',None,P,U)
    labelnew = g('label_new',P,S); labelset = g('label_set_text',None,P,S)
    align = g('label_set_xalign',None,P,C.c_float)
    name = g('widget_set_name',None,P,S)
    markup = g('label_set_markup',None,P,S)
    sensitive = g('widget_set_sensitive',None,P,B)
    showall = g('widget_show_all',None,P)
    destroy = g('widget_destroy',None,P)
    combo_new = g('combo_box_text_new',P); combo_append = g('combo_box_text_append_text',None,P,S)
    combo_set = g('combo_box_set_active',None,P,I); combo_get = g('combo_box_get_active',I,P)
    entry_new = g('entry_new',P); entry_get = g('entry_get_text',S,P); entry_set = g('entry_set_text',None,P,S)
    buttonnew = g('button_new_with_label',P,S)
    toggled = g('toggle_button_get_active',B,P)
    spinner_start = g('spinner_start',None,P); spinner_stop = g('spinner_stop',None,P)
    connect = bind(gobj,'g_signal_connect_data',C.c_ulong,P,S,P,P,P,I)
    idle = bind(glib,'g_idle_add',U,P,P); timeout = bind(glib,'g_timeout_add_seconds',U,U,P,P)
    callbacks = []
    def on(widget, event, fn, returns=False):
        # delete-event has an extra GdkEvent* argument.
        typ = C.CFUNCTYPE(B if returns else None, P, P, P) if event == 'delete-event' else C.CFUNCTYPE(None,P,P)
        cb = typ(fn); callbacks.append(cb); connect(widget,s(event),C.cast(cb,P),None,None,0)
    def later(fn):
        typ = C.CFUNCTYPE(B,P)
        def invoke(_): fn(); return 0
        cb = typ(invoke); callbacks.append(cb); idle(C.cast(cb,P),None)
    def label(text, ident=None):
        w = labelnew(s(text)); align(w,0)
        if ident: name(w,s(ident))
        return w
    def btn(text, parent, ident=None):
        w = buttonnew(s(text)); pack(parent,w,0,0,0)
        if ident: name(w,s(ident))
        return w
    outer = g('scrolled_window_new',P,P,P)(None,None); add(window,outer)
    g('scrolled_window_set_policy',None,P,I,I)(outer,2,1)
    root = boxnew(1,10); border(root,24); add(outer,root)
    header=boxnew(0,15); pack(root,header,0,0,0)
    try:
        ip=icon_path()
        g('window_set_icon_name',None,P,S)(window,s(APP_ID))
        g('window_set_icon_from_file',B,P,S,P)(window,s(ip),None)
        pixlib=C.CDLL('libgdk_pixbuf-2.0.so.0')
        pix=bind(pixlib,'gdk_pixbuf_new_from_file_at_scale',P,S,I,I,B,P)(s(ip),64,64,1,None)
        if pix:
            image=g('image_new_from_pixbuf',P,P)(pix); pack(header,image,0,0,0)
            bind(gobj,'g_object_unref',None,P)(pix)
    except (OSError,ValueError): pass
    titles=boxnew(1,2); pack(header,titles,1,1,0)
    for t,n in [('SEPULCHERS CIRCLE','eyebrow'),('Update Companion','headline'),('Addon suite  •  Release manager','muted')]:
        pack(titles,label(t,n),0,0,0)
    pack(root,g('separator_new',P,I)(0),0,0,4)
    pack(root,label('WoW Forever installation','section'),0,0,0)
    row = boxnew(0,8); pack(root,row,0,0,0)
    pathentry = entry_new(); pack(row,pathentry,1,1,0)
    g('entry_set_placeholder_text',None,P,S)(pathentry,s('Select your Interface/AddOns folder'))
    browse = btn('Browse…',row)
    pack(root,label('Addon release channel','section'),0,0,0)
    row = boxnew(0,18); pack(root,row,0,0,0)
    development=g('radio_button_new_with_label',P,P,S)(None,s('Development'))
    stable=g('radio_button_new_with_label_from_widget',P,P,S)(development,s('Stable only'))
    pack(row,development,0,0,0); pack(row,stable,0,0,0)
    pack(root,label('Development includes alpha and beta builds.','muted'),0,0,0)
    c = config(); entry_set(pathentry,s(c.get('addons','')))
    g('toggle_button_set_active',None,P,B)(stable if c.get('channel')=='stable' else development,1)
    pack(root,label('Managed addons','section'),0,0,0)
    cards = boxnew(0,14); pack(root,cards,0,0,4)
    values = []
    for title in ('MAPS INSTALLED','ADDON UPDATES'):
        card = boxnew(1,5); name(card,s('version_card')); pack(cards,card,1,1,0)
        pack(card,label(title,'eyebrow'),0,0,0)
        v = label('—','version'); pack(card,v,0,0,0); values.append(v)
    controls = boxnew(0,8); pack(root,controls,0,0,0)
    check = btn('Check for updates',controls)
    install = btn('Update all',controls,'primary')
    spin = g('spinner_new',P)(); pack(controls,spin,0,0,0)
    state = label('Choose your game folder to get started.','muted'); pack(root,state,0,0,0)
    pack(root,g('separator_new',P,I)(0),0,0,4)
    pack(root,label('Update Companion','section'),0,0,0)
    companion_state=label('Installed: v'+VERSION+'  •  Available: not checked','muted'); pack(root,companion_state,0,0,0)
    companion_row=boxnew(0,8); pack(root,companion_row,0,0,0)
    cc=btn('Check companion',companion_row); cu=btn('Update companion',companion_row,'primary'); sensitive(cu,0)
    scroll = g('scrolled_window_new',P,P,P)(None,None); pack(root,scroll,1,1,0)
    g('widget_set_size_request',None,P,I,I)(scroll,-1,108)
    g('scrolled_window_set_policy',None,P,I,I)(scroll,1,1)
    view = g('text_view_new',P)(); name(view,s('activity')); add(scroll,view)
    g('text_view_set_editable',None,P,B)(view,0); g('text_view_set_cursor_visible',None,P,B)(view,0)
    g('text_view_set_wrap_mode',None,P,I)(view,2)
    buf = g('text_view_get_buffer',P,P)(view); textset = g('text_buffer_set_text',None,P,S,I)
    textset(buf,s('Activity log. No files are replaced until you confirm an installation.'),-1)
    foot = boxnew(0,8); pack(root,foot,0,0,0)
    pack(foot,label('v0.4.3  ·  No background service','muted'),1,1,0)
    shortcut = btn('Add app-menu shortcut',foot)
    # GTK theme stylesheet; preserves native controls and keyboard navigation.
    css = g('css_provider_new',P)()
    style = b'''window, dialog, messagedialog {background:#202326;color:#e9e6df;} label {color:#e9e6df;} #headline {font-size:27px;font-weight:700;} #eyebrow {font-size:11px;font-weight:700;letter-spacing:1px;color:#d8b576;} #muted {color:#b9bdc1;} #section {font-weight:700;} #version_card {background:#2c3034;border:1px solid #41464a;border-radius:7px;padding:12px;} #version {font-size:18px;font-weight:700;} button {background-image:none;background-color:#34393e;color:#e9e6df;border:1px solid #525960;box-shadow:none;text-shadow:none;} button:hover {background-color:#42494f;} button:disabled {opacity:.5;} entry {background:#171a1d;color:#e9e6df;border-color:#525960;box-shadow:none;} #primary {background-image:none;background-color:#a67c36;color:#fff;border-color:#c8a35e;font-weight:700;} #primary:hover {background-color:#bb9047;} #primary:disabled {opacity:.5;} #activity text {background:#171a1d;color:#c3c8cd;} #activity {font-family:monospace;font-size:11px;padding:8px;}'''
    g('css_provider_load_from_data',B,P,S,C.c_ssize_t,P)(css,style,-1,None)
    screen = g('widget_get_screen',P,P)(window); g('style_context_add_provider_for_screen',None,P,P,U)(screen,css,600)
    busy = False; companion_available=False; startup_companion_pending=False
    def message(text, confirm=False):
        # Fixed format string prevents interpreting any user path as printf format.
        f = gtk.gtk_message_dialog_new; f.restype=P; f.argtypes=[P,I,I,I,S]
        d=f(window,3,2 if confirm else 0,4 if confirm else 1,b'%s',s(text))
        r=g('dialog_run',I,P)(d); destroy(d); return r == -8 if confirm else True
    def getpath(): return entry_get(pathentry).decode('utf-8','replace').strip()
    def refresh():
        try: labelset(values[0],s(installed(valid_path(getpath()))))
        except ValueError: labelset(values[0],s('Not configured'))
    def finish(code,out,path):
        nonlocal busy,startup_companion_pending
        busy=False; spinner_stop(spin)
        for w in (pathentry,browse,development,stable,check,install,cc,cu): sensitive(w,1)
        sensitive(cu,companion_available)
        status,latest=result_text(code,out); labelset(state,s(status)); labelset(values[1],s(latest)); textset(buf,s(out or status),-1); refresh()
        if startup_companion_pending:
            startup_companion_pending=False; later(lambda:companion_begin())
    def begin(apply=False,quiet=False):
        nonlocal busy
        if busy: return
        try: path=valid_path(getpath())
        except ValueError as e:
            if not quiet: message(str(e))
            return
        if apply and not message('Close WoW completely before installing.\n\nInstall available updates for all managed installed addons?',True): return
        entry_set(pathentry,s(path)); busy=True; spinner_start(spin)
        for w in (pathentry,browse,development,stable,check,install,cc,cu): sensitive(w,0)
        labelset(state,s('Installing update…' if apply else 'Checking GitHub…'))
        selected='stable' if toggled(stable) else 'development'
        def work():
            try: code,out=execute(path,selected,apply)
            except Exception as e: code,out=1,str(e)
            later(lambda:finish(code,out,path))
        threading.Thread(target=work,daemon=True).start()
    def companion_begin(apply=False):
        nonlocal busy
        if busy: return
        if apply and not message('Install the latest verified companion release and restart this application? Your addon and settings will be preserved.',True): return
        busy=True; spinner_start(spin)
        for w in (pathentry,browse,development,stable,check,install,cc,cu): sensitive(w,0)
        labelset(companion_state,s('Downloading companion…' if apply else 'Checking companion releases…'))
        def complete(code,out):
            nonlocal busy,companion_available
            busy=False; spinner_stop(spin)
            for w in (pathentry,browse,development,stable,check,install,cc): sensitive(w,1)
            companion_available=not code and 'Companion update available.' in out
            sensitive(cu,companion_available)
            m=re.search(r'^Companion version: (.+)$',out,re.M)
            desc='Check failed' if code else ('v'+m[1] if m else 'No release published')
            labelset(companion_state,s('Installed: v'+VERSION+'  •  Available: '+desc)); textset(buf,s(out),-1)
            if not code and 'Companion updated. Restart to apply.' in out:
                try:
                    subprocess.Popen([ENGINE,'--gui'],start_new_session=True)
                    destroy(window)
                except OSError as e: message('Update installed. Reopen the application manually: '+str(e))
        def work():
            try: code,out=companion_action(apply)
            except Exception as e: code,out=1,str(e)
            later(lambda:complete(code,out))
        threading.Thread(target=work,daemon=True).start()
    def choose(*_):
        k=shutil.which('kdialog')
        if k:
            r=subprocess.run([k,'--title','Choose WoW Forever folder','--getexistingdirectory',getpath() or str(Path.home())],capture_output=True,text=True)
            p=r.stdout.strip() if r.returncode==0 else ''
        else:
            f=gtk.gtk_file_chooser_dialog_new; f.restype=P; f.argtypes=[S,P,I,S,I,S,I,P]
            d=f(b'Choose WoW Forever folder',window,2,b'Cancel',-6,b'Select',-3,None)
            g('file_chooser_set_current_folder',B,P,S)(d,s(getpath() or Path.home()))
            p=''
            if g('dialog_run',I,P)(d)==-3:
                ptr=g('file_chooser_get_filename',P,P)(d)
                if ptr: p=os.fsdecode(C.string_at(ptr)); bind(glib,'g_free',None,P)(ptr)
            destroy(d)
        if p:
            try:
                entry_set(pathentry,s(valid_path(p))); refresh()
                labelset(state,s('Folder selected — click Check for updates.')); labelset(values[1],s('—'))
            except ValueError as e: message(str(e))
    def add_shortcut(*_):
        try:
            target=Path(os.environ.get('XDG_DATA_HOME') or Path.home()/'.local/share')/'applications'/'sepulchers-circle-update-companion.desktop'
            target.parent.mkdir(parents=True,exist_ok=True)
            if '\n' in ENGINE or '\r' in ENGINE: raise ValueError('Unsupported executable path')
            escaped=ENGINE.replace('\\','\\\\').replace('"','\\"').replace('`','\\`').replace('$','\\$').replace('%','%%')
            # Desktop entry escaping is a separate layer from Exec quoting.
            escaped=escaped.replace('\\','\\\\')
            ip=icon_path()
            target.write_text('[Desktop Entry]\nType=Application\nName='+TITLE+'\nExec="'+escaped+'"\nIcon='+str(ip)+'\nStartupWMClass=sepulchers-circle-update-companion\nTerminal=false\nCategories=Game;Utility;\n')
            message('Application shortcut added. Keep this executable in its current folder.')
        except (OSError,ValueError) as e: message(str(e))
    def close(*_):
        if busy:
            message('An operation is in progress. Please allow it to finish before closing.'); return 1
        return 0
    on(window,'delete-event',close,True); on(window,'destroy',lambda *_:g('main_quit',None)())
    on(browse,'clicked',choose); on(check,'clicked',lambda *_:begin()); on(install,'clicked',lambda *_:begin(True)); on(shortcut,'clicked',add_shortcut)
    on(pathentry,'changed',lambda *_:refresh()); on(stable,'toggled',lambda *_:labelset(values[1],s('—')))
    on(cc,'clicked',lambda *_:companion_begin()); on(cu,'clicked',lambda *_:companion_begin(True))
    refresh(); showall(window)
    if os.environ.get('SC_GUI_SMOKE_TEST') == '1':
        # For automated Xvfb tests only.
        cb=C.CFUNCTYPE(B,P)(lambda _: (destroy(window),0)[1]); callbacks.append(cb); timeout(1,C.cast(cb,P),None)
    elif getpath():
        try: valid_path(getpath()); startup_companion_pending=True; later(lambda:begin(quiet=True))
        except ValueError: later(lambda:companion_begin())
    else: later(lambda:companion_begin())
    g('main',None)()


if __name__ == '__main__':
    try:
        desktop()
    except (OSError, RuntimeError) as e:
        if not kdialog_fallback():
            print(f'{TITLE}: {e}. Install gtk3 or kdialog.',file=sys.stderr); sys.exit(1)
