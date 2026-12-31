"""UPower fixture for the private nested test bus. No system bus calls."""
from pathlib import Path
import os
import sys
import xml.etree.ElementTree as ET

import dbus
import dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib

POWER = "org.freedesktop.UPower"
DEVICE = POWER + ".Device"
ROOT = "/org/freedesktop/UPower"
DISPLAY = ROOT + "/devices/DisplayDevice"
PROPS = "org.freedesktop.DBus.Properties"


def properties(interface):
    spec = ET.parse(f"/usr/share/dbus-1/interfaces/{interface}.xml")
    defaults = {"s": dbus.String(""), "b": dbus.Boolean(False), "i": dbus.Int32(0),
                "u": dbus.UInt32(0), "t": dbus.UInt64(0), "x": dbus.Int64(0),
                "d": dbus.Double(0)}
    return {p.get("name"): defaults[p.get("type")] for p in spec.iter("property")
            if p.get("type") in defaults}


class Properties(dbus.service.Object):
    def __init__(self, bus, path, interface):
        super().__init__(bus, path)
        self.interface = interface
        self.values = properties(interface)

    @dbus.service.method(PROPS, in_signature="s", out_signature="a{sv}")
    def GetAll(self, interface):
        return self.values if interface == self.interface else {}

    @dbus.service.method(PROPS, in_signature="ss", out_signature="v")
    def Get(self, interface, name):
        return self.GetAll(interface)[name]

    @dbus.service.signal(PROPS, signature="sa{sv}as")
    def PropertiesChanged(self, interface, changed, invalidated):
        pass

    def update(self, **changes):
        self.values.update(changes)
        self.PropertiesChanged(self.interface, changes, [])


class Power(Properties):
    @dbus.service.method(POWER, out_signature="ao")
    def EnumerateDevices(self):
        return []

    @dbus.service.method(POWER, out_signature="o")
    def GetDisplayDevice(self):
        return DISPLAY

    @dbus.service.method("org.shayar.Test", in_signature="b")
    def SetBattery(self, on_battery):
        self.device.update(State=dbus.UInt32(2 if on_battery else 1))
        self.update(OnBattery=on_battery)


if __name__ == "__main__":
    DBusGMainLoop(set_as_default=True)
    address = os.environ["DBUS_SYSTEM_BUS_ADDRESS"]
    if not address.startswith(f"unix:path={Path.cwd()}/power.sock"):
        sys.exit("Expected the temporary test socket")
    bus = dbus.bus.BusConnection(address)
    power = Power(bus, ROOT, POWER)
    power.values.update(DaemonVersion="1.90", LidIsPresent=True)
    power.device = Properties(bus, DISPLAY, DEVICE)
    power.device.values.update(Type=dbus.UInt32(2), State=dbus.UInt32(1),
                               IsPresent=True, PowerSupply=True, Percentage=70.0,
                               Energy=35.0, EnergyFull=50.0, EnergyFullDesign=50.0)
    owner = dbus.service.BusName(POWER, bus=bus, do_not_queue=True)
    Path("power.ready").touch()
    GLib.MainLoop().run()
