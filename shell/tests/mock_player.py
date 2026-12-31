"""Minimal MPRIS player for the nested session bus."""
import dbus
import dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib

ROOT = "org.mpris.MediaPlayer2"
PLAYER = ROOT + ".Player"
PROPS = "org.freedesktop.DBus.Properties"


class Player(dbus.service.Object):
    def __init__(self, bus):
        super().__init__(bus, "/org/mpris/MediaPlayer2")
        self.values = {
            ROOT: {"Identity": "Shayar fixture", "CanQuit": False, "CanRaise": False},
            PLAYER: {
                "PlaybackStatus": "Paused", "Position": dbus.Int64(0), "Rate": 1.0,
                "CanSeek": False, "CanGoNext": False, "CanGoPrevious": False,
                "CanControl": True, "CanPlay": True, "CanPause": True,
                "Metadata": dbus.Dictionary({
                    "mpris:trackid": dbus.ObjectPath("/test/track"),
                    "mpris:length": dbus.Int64(120000000), "xesam:title": "Fixture"
                }, signature="sv")
            }
        }

    @dbus.service.method(PROPS, in_signature="s", out_signature="a{sv}")
    def GetAll(self, interface):
        return self.values.get(interface, {})

    @dbus.service.method(PROPS, in_signature="ss", out_signature="v")
    def Get(self, interface, name):
        return self.GetAll(interface)[name]

    @dbus.service.signal(PROPS, signature="sa{sv}as")
    def PropertiesChanged(self, interface, changed, invalidated):
        pass

    @dbus.service.method(PLAYER)
    def Play(self):
        self.values[PLAYER]["PlaybackStatus"] = "Playing"
        self.PropertiesChanged(PLAYER, {"PlaybackStatus": "Playing"}, [])

    @dbus.service.method(PLAYER)
    def Pause(self):
        self.values[PLAYER]["PlaybackStatus"] = "Paused"
        self.PropertiesChanged(PLAYER, {"PlaybackStatus": "Paused"}, [])


DBusGMainLoop(set_as_default=True)
bus = dbus.SessionBus()
player = Player(bus)
name = dbus.service.BusName(ROOT + ".shayarfixture", bus)
GLib.MainLoop().run()
