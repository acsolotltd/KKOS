import importlib.machinery, importlib.util, os, struct, tempfile, unittest, uuid, zlib
from pathlib import Path

path = str(Path(__file__).parent.parent / "installer" / "kk-install")
loader = importlib.machinery.SourceFileLoader("kkinstall", path)
spec = importlib.util.spec_from_loader("kkinstall", loader)
K = importlib.util.module_from_spec(spec); loader.exec_module(K)


def parse_gpt(f, sector):
    """Independent GPT reader/validator written from the UEFI spec (shares no code with the writer)."""
    size = os.fstat(f.fileno()).st_size; total = size // sector; last = total - 1
    def rd(lba, n=1): f.seek(lba * sector); return f.read(n * sector)
    mbr = rd(0)
    assert mbr[510:512] == b"\x55\xaa", "MBR signature"
    ptype, start, cnt = mbr[446 + 4], *struct.unpack("<II", mbr[446 + 8:446 + 16])
    assert (ptype, start) == (0xEE, 1) and cnt == min(total - 1, 0xFFFFFFFF), "protective MBR"
    res = {}
    for name, lba in (("primary", 1), ("backup", last)):
        h = rd(lba)[:92]
        sig, rev, hsz, crc, _, my, alt, first, lastu, guid, elba, n, esz, ecrc = struct.unpack("<8sIIIIQQQQ16sQIII", h)
        assert sig == b"EFI PART" and rev == 0x10000 and hsz == 92
        assert zlib.crc32(h[:16] + b"\0\0\0\0" + h[20:]) & 0xFFFFFFFF == crc, f"{name} header crc"
        assert my == lba and alt == (last if lba == 1 else 1)
        ents = rd(elba, (n * esz + sector - 1) // sector)[:n * esz]
        assert zlib.crc32(ents) & 0xFFFFFFFF == ecrc, f"{name} entries crc"
        parts = []
        for i in range(n):
            e = ents[i * esz:(i + 1) * esz]
            tp, uq, lo, hi, attr, nm = struct.unpack("<16s16sQQQ72s", e)
            if tp != b"\0" * 16:
                parts.append(dict(type=uuid.UUID(bytes_le=tp), guid=uuid.UUID(bytes_le=uq), lo=lo, hi=hi,
                                  name=nm.decode("utf-16le").rstrip("\0")))
        res[name] = dict(first=first, last=lastu, guid=guid, parts=parts, elba=elba, ecrc=ecrc)
    return res


class GPT(unittest.TestCase):
    def check(self, gib, sector):
        total = gib * 2**30 // sector
        with tempfile.NamedTemporaryFile() as t:
            t.truncate(total * sector)
            L = K.write_gpt(t.name, total, sector)
            with open(t.name, "rb") as f:
                g = parse_gpt(f, sector)
        p, b = g["primary"], g["backup"]
        self.assertEqual(p["parts"], b["parts"]); self.assertEqual(p["guid"], b["guid"])
        self.assertEqual(p["ecrc"], b["ecrc"])
        esp, root = p["parts"]
        self.assertEqual(esp["type"], K.ESP_TYPE); self.assertEqual(root["type"], K.LINUX_TYPE)
        self.assertEqual(root["name"], "kingkong-root")
        al = 2**20 // sector
        self.assertEqual(esp["lo"] % al, 0); self.assertEqual(root["lo"] % al, 0)      # 1 MiB aligned
        self.assertEqual((esp["hi"] - esp["lo"] + 1) * sector, 512 * 2**20)             # ESP is 512 MiB
        self.assertLess(esp["hi"], root["lo"])                                          # no overlap
        self.assertGreaterEqual(esp["lo"], p["first"]); self.assertLessEqual(root["hi"], p["last"])
        self.assertGreater((root["hi"] - root["lo"] + 1) * sector, (gib - 1) * 2**30 - 2**21)  # root uses the rest
        self.assertEqual(p["elba"], 2); self.assertEqual(b["elba"], total - 1 - L["entries_sectors"])

    def test_512(self): self.check(4, 512)
    def test_4k_sectors(self): self.check(8, 4096)
    def test_odd_size(self):
        total = 20 * 2**30 // 512 + 12345
        with tempfile.NamedTemporaryFile() as t:
            t.truncate(total * 512); K.write_gpt(t.name, total, 512)
            with open(t.name, "rb") as f: parse_gpt(f, 512)
    def test_too_small(self):
        with self.assertRaises(K.InstallError): K.gpt_layout(1 * 2**30 // 512)
    def test_wipes_old_signature(self):
        total = 3 * 2**30 // 512
        with tempfile.NamedTemporaryFile() as t:
            t.truncate(total * 512); t.seek(0); t.write(b"\xEB\x58GRUB-OLD" * 100); t.flush()
            K.write_gpt(t.name, total, 512)
            self.assertNotIn(b"GRUB-OLD", open(t.name, "rb").read(2**20))


class Text(unittest.TestCase):
    def test_part_path(self):
        self.assertEqual(K.part_path("/dev/sda", 1), "/dev/sda1")
        self.assertEqual(K.part_path("/dev/nvme0n1", 2), "/dev/nvme0n1p2")
        self.assertEqual(K.part_path("/dev/mmcblk0", 1), "/dev/mmcblk0p1")
        self.assertEqual(K.part_path("/dev/vda", 2), "/dev/vda2")
    def test_fstab(self):
        t = K.make_fstab("aaaa", "BBBB-1111")
        self.assertIn("UUID=aaaa / ext4", t); self.assertIn("UUID=BBBB-1111 /boot/efi vfat", t)
    def test_shadow(self):
        s = K.set_root_hash("root:!:19000:0:99999:7:::\nnobody:*:1:0:::::\n", "$6$x$y")
        lines = s.splitlines()
        self.assertTrue(lines[0].startswith("root:$6$x$y:")); self.assertEqual(lines[1], "nobody:*:1:0:::::")
        self.assertTrue(K.set_root_hash("", "$6$h").startswith("root:$6$h:"))
    def test_hostname(self):
        for ok in ("kingkong", "a", "my-host1"): self.assertTrue(K.valid_hostname(ok), ok)
        for bad in ("", "-x", "x-", "a b", "a_b", "a" * 64, "x;rm"): self.assertFalse(K.valid_hostname(bad), bad)


class Disks(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp()); s = self.tmp / "sys"
        K.SYS = s; K.MOUNTS = self.tmp / "mounts"
        def disk(name, gib, model, removable=0, parent=None):
            d = s / "devices" / name; (d / "queue").mkdir(parents=True)
            (d / "size").write_text(str(gib * 2**30 // 512)); (d / "queue/logical_block_size").write_text("512")
            (d / "removable").write_text(str(removable)); (d / "device").mkdir(); (d / "device/model").write_text(model)
            (s / "block").mkdir(exist_ok=True); (s / "block" / name).symlink_to(d)
            (s / "class/block").mkdir(parents=True, exist_ok=True); (s / "class/block" / name).symlink_to(d)
            return d
        def part(disk, name):
            p = s / "devices" / disk / name; p.mkdir(); (p / "partition").write_text("1")
            (s / "class/block" / name).symlink_to(p)
        disk("sda", 64, "SSD"); disk("sdb", 16, "USB STICK", 1); disk("sdc", 1, "TINY"); disk("nvme0n1", 512, "NVME")
        for n in ("loop0", "sr0"): disk(n, 4, "x")
        part("sdb", "sdb1"); part("nvme0n1", "nvme0n1p1"); part("sda", "sda1")
        K.MEDIUM = "/run/medium"
        K.MOUNTS.write_text("/dev/sdb1 /run/medium iso9660 ro 0 0\n/dev/nvme0n1p1 /data ext4 rw 0 0\n/dev/sda1 /x ext4 rw 0 0\n")
    def test_guards(self):
        d = {x["name"]: x for x in K.list_disks()}
        self.assertNotIn("loop0", d); self.assertNotIn("sr0", d)                      # virtual devices hidden
        self.assertEqual(d["sdb"]["why"], "this is the live boot medium")              # never erase the USB we booted
        self.assertEqual(d["sdc"]["why"], "smaller than 2 GiB")
        self.assertEqual(d["nvme0n1"]["why"], "has mounted partitions")                # mounted => refuse
        self.assertEqual(d["sda"]["why"], "has mounted partitions")
        self.assertTrue(d["sdb"]["removable"])
    def test_free_disk_is_allowed(self):
        K.MOUNTS.write_text("/dev/sdb1 /run/medium iso9660 ro 0 0\n")
        d = {x["name"]: x for x in K.list_disks()}
        self.assertEqual(d["sda"]["why"], ""); self.assertEqual(d["nvme0n1"]["why"], "")
    def test_live_medium_whole_disk(self):             # ISO written raw to /dev/sdb (no partition table)
        K.MOUNTS.write_text("/dev/sdb /run/medium iso9660 ro 0 0\n")
        self.assertEqual(K.live_medium_disk(), "sdb")


if __name__ == "__main__":
    unittest.main()
