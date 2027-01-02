import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import St from 'gi://St';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import * as PopupMenu from 'resource:///org/gnome/shell/ui/popupMenu.js';

const HELPER = '/usr/lib/ap-routr/helper';
const PORTAL_SHOW = '/usr/lib/ap-routr/portal-show';
const PORTAL_STATUS = '/run/hotspot-portal-status';
const CLOSED = '/etc/ap-routr/closed';

function run(argv, done) {
    const p = Gio.Subprocess.new(argv, Gio.SubprocessFlags.STDOUT_PIPE | Gio.SubprocessFlags.STDERR_MERGE);
    p.communicate_utf8_async(null, null, (o, res) => {
        const [, out] = o.communicate_utf8_finish(res);
        done?.(o.get_successful(), out.trim());
    });
}

export default class HotspotExtension extends Extension {
    enable() {
        this._closed = Gio.File.new_for_path(CLOSED);
        this._monitor = this._closed.monitor_file(Gio.FileMonitorFlags.NONE, null);
        this._monitor.connect('changed', () => this._sync());
        this._sync();
    }

    _sync() {
        if (this._closed.query_exists(null) || !GLib.file_test(HELPER, GLib.FileTest.EXISTS))
            this._hide();
        else if (!this._button)
            this._show();
    }

    _show() {
        this._button = new PanelMenu.Button(0.5, 'Hotspot');
        this._icon = new St.Icon({style_class: 'system-status-icon', gicon: Gio.icon_new_for_string(`${this.path}/local-hotspot-symbolic.svg`)});
        this._button.add_child(this._icon);
        this._status = new PopupMenu.PopupMenuItem('Checking', {reactive: false});
        this._switch = new PopupMenu.PopupSwitchMenuItem('Hotspot', false);
        this._switch.connect('toggled', (_, on) => this._syncing || this._helper(on ? 'start' : 'stop'));
        const menu = this._button.menu;
        menu.addAction('Show App', () => run(['ap-routr']));
        menu.addMenuItem(this._status);
        menu.addMenuItem(this._switch);
        menu.addAction('Restart NetworkManager', () => this._helper('restart-nm'));
        this._loginItem = menu.addAction('Login to network', () => this._showLogin());
        this._loginItem.visible = false;
        menu.addAction('Close App', () => this._helper('quit'));
        menu.connect('open-state-changed', () => this._refresh());
        Main.panel.addToStatusArea(this.uuid, this._button);
        this._timer = GLib.timeout_add_seconds(GLib.PRIORITY_DEFAULT, 1, () => {
            this._refresh();
            return GLib.SOURCE_CONTINUE;
        });
        this._events = Gio.Subprocess.new(['stdbuf', '-oL', 'iw', 'event'], Gio.SubprocessFlags.STDOUT_PIPE);
        this._listen(new Gio.DataInputStream({base_stream: this._events.get_stdout_pipe()}));
        this._refresh();
    }

    _listen(stream) {
        stream.read_line_async(GLib.PRIORITY_DEFAULT, null, (o, res) => {
            const [line] = o.read_line_finish(res);
            if (line === null || !this._button)
                return;
            this._refresh();
            this._listen(stream);
        });
    }

    _helper(cmd) {
        this._status.label.text = 'Working';
        run(['pkexec', HELPER, cmd], (ok, out) => {
            if (!ok && this._button)
                Main.notify('Hotspot', out);
            if (this._button)
                this._refresh();
        });
    }

    _showLogin() {
        run(['pkexec', PORTAL_SHOW], (ok, out) => {
            if (!ok && this._button)
                Main.notify('Hotspot', out || 'No login page found.');
        });
    }

    _refreshLoginStatus() {
        run(['cat', PORTAL_STATUS], (ok, out) => {
            if (this._loginItem)
                this._loginItem.visible = ok && out === 'needed';
        });
    }

    _refresh() {
        run([HELPER, 'status'], (ok, out) => {
            if (!ok || !this._button)
                return;
            const [kind, count] = out.split(' ');
            const on = kind !== 'off';
            const n = Number(count);
            this._status.label.text = kind === 'app' ? `On, ${n} device${n === 1 ? '' : 's'}` : on ? 'System hotspot on' : 'Off';
            this._syncing = true; this._switch.setToggleState(on); this._syncing = false;
            this._icon.gicon = Gio.icon_new_for_string(`${this.path}/local-hotspot${on ? '' : '-off'}-symbolic.svg`);
        });
        this._refreshLoginStatus();
    }

    _hide() {
        if (!this._button)
            return;
        GLib.source_remove(this._timer);
        this._events.force_exit();
        this._button.destroy();
        this._button = null;
        this._loginItem = null;
    }

    disable() {
        this._monitor.cancel();
        this._monitor = null;
        this._hide();
    }
}
