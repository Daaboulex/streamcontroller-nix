from StreamDeck.DeviceManager import DeviceManager


class AskedIds:
    def __init__(self):
        self.ids = []

    def enumerate(self, vid, pid):
        self.ids.append((vid, pid))
        return []


asked = AskedIds()
manager = DeviceManager(transport="dummy")
manager.transport = asked
manager.enumerate()
if not asked.ids:
    raise SystemExit("the deck library asked its transport for no device")
for vid, pid in sorted(set(asked.ids)):
    print(
        f'SUBSYSTEM=="hidraw", ATTRS{{idVendor}}=="{vid:04x}", '
        f'ATTRS{{idProduct}}=="{pid:04x}", TAG+="uaccess"'
    )
