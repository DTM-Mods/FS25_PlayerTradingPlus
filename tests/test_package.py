"""Checks of the shipped files that need no Lua run: modDesc.xml, the texts, depot.xml and depot.i3d, the GUI XML.
Run through tests/run_all.py (run(mod_dir) returns passed, failed, output lines)."""
import pathlib
import re
import xml.etree.ElementTree as ET

try:
    import lupa.lua51 as lua51
    LuaRuntime = lua51.LuaRuntime
except ImportError:
    import lupa
    LuaRuntime = lupa.LuaRuntime

CONTINUE_RE = re.compile(r"(?<![\w.:'\"])continue(?![\w])")


class Checker:
    def __init__(self, verbose):
        self.passed, self.failed, self.out, self.verbose = 0, 0, [], verbose

    def __call__(self, name, cond, info=None):
        if cond:
            self.passed += 1
            if self.verbose:
                self.out.append("PASS " + name)
        else:
            self.failed += 1
            self.out.append("FAIL " + name + ("" if info is None else "  " + str(info)))


def i3d_nodes(i3d_root):
    """depot.i3d: the node a mapping path like "0>6|15" points to (components, then child indices)."""
    scene = i3d_root.find("Scene")
    comps = list(scene)

    def resolve(path):
        comp, _, rest = path.partition(">")
        node = comps[int(comp)]
        for idx in [p for p in rest.split("|") if p != ""]:
            kids = [k for k in node if k.tag in ("TransformGroup", "Shape", "Light", "Camera", "AudioSource", "Dynamic")]
            node = kids[int(idx)]
        return node
    return resolve


def run(mod, verbose=False):
    mod = pathlib.Path(mod)
    check = Checker(verbose)
    desc = ET.parse(mod / "modDesc.xml").getroot()
    texts = {e.get("name"): e.findtext("en") for e in desc.find("l10n").iter("text")}
    en_desc = desc.find("description").findtext("en")

    # MOD-001
    check("MOD-001 descVersion 116", desc.get("descVersion") == "116", desc.get("descVersion"))
    check("MOD-001 author", desc.findtext("author") == "DTM Mods, PropaineX", desc.findtext("author"))
    check("MOD-001 English title", desc.find("title").findtext("en") == "Player Trading+ Pro Edition")
    icon = desc.findtext("iconFilename")
    check("MOD-001 icon is the mod's dds", icon == "icon_PlayerTradingPlus.dds" and (mod / icon).is_file(), icon)
    check("MOD-001 multiplayer supported", desc.find("multiplayer").get("supported") == "true")

    # MOD-002
    scripts = [e.get("filename") for e in desc.find("extraSourceFiles").iter("sourceFile")]
    want = ["scripts/UWMInvoice.lua", "scripts/UWMListing.lua", "scripts/UWMStock.lua", "scripts/UWMPallets.lua",
            "scripts/UWMManager.lua", "scripts/UWMEvents.lua", "scripts/UWMPickup.lua", "scripts/gui/UWMGui.lua",
            "scripts/gui/UWMWizard.lua", "scripts/gui/UWMOrderDialog.lua", "scripts/gui/UWMCoopDialog.lua",
            "scripts/gui/UWMApproveDialog.lua", "scripts/gui/UWMFrame.lua", "scripts/PlayerTradingPlus.lua"]
    check("MOD-002 extraSourceFiles in this order", scripts == want, scripts)
    check("MOD-002 every listed script exists", all((mod / s).is_file() for s in scripts))

    # MOD-003
    spec = desc.find("placeableSpecializations").find("specialization")
    check("MOD-003 specialization uwmDepot = UWMDepot in scripts/UWMDepot.lua", spec.get("name") == "uwmDepot"
          and spec.get("className") == "UWMDepot" and spec.get("filename") == "scripts/UWMDepot.lua"
          and (mod / "scripts/UWMDepot.lua").is_file())
    ptype = desc.find("placeableTypes").find("type")
    check("MOD-003 placeable type uwmDepot from simplePlaceable with the specialization", ptype.get("name") == "uwmDepot"
          and ptype.get("parent") == "simplePlaceable" and [s.get("name") for s in ptype.iter("specialization")] == ["uwmDepot"])
    items = [e.get("xmlFilename") for e in desc.find("storeItems").iter("storeItem")]
    check("MOD-003 one store item: the depot", items == ["placeables/depot/depot.xml"], items)

    # MOD-004 / MOD-005 (was tests/check.py)
    lua = LuaRuntime()
    parse = lua.execute("return function(s) local f, e = loadstring(s) return e end")
    lua_files = sorted((mod / "scripts").rglob("*.lua"))
    bad = []
    for f in lua_files:
        err = parse(CONTINUE_RE.sub("do end", f.read_text(encoding="utf-8")))
        if err is not None:
            bad.append(f"{f.name}: {err}")
    check("MOD-005 every Lua file parses as Lua 5.1", len(lua_files) >= 15 and not bad, bad)
    bad_xml = []
    xml_files = [mod / "modDesc.xml"] + sorted((mod / "gui").glob("*.xml")) + sorted((mod / "placeables").rglob("*.xml"))
    for f in xml_files:
        try:
            ET.parse(f)
        except ET.ParseError as e:
            bad_xml.append(f"{f.name}: {e}")
    check("MOD-005 every XML file parses", not bad_xml, bad_xml)
    used = set()
    for f in lua_files:
        used |= set(re.findall(r'"(uwm_[A-Za-z]+_?[A-Za-z]*)"', f.read_text(encoding="utf-8")))
    for f in xml_files:
        used |= set(re.findall(r"\$l10n_(uwm_\w+)", f.read_text(encoding="utf-8")))
    missing = sorted(k for k in used if not texts.get(k))
    check("MOD-004 every text key the scripts and XML use has an English text", len(used) > 300 and not missing, missing)
    check("MOD-004 the KWh / Discount / Them twins the code builds exist",
          all(texts.get(k) for k in ["uwm_wizard_litersKWh", "uwm_wizard_priceKWh", "uwm_wizard_marketHintKWh",
                                     "uwm_summary_priceKWh", "uwm_notify_newBillDiscount", "uwm_notify_newOrderDiscount",
                                     "uwm_notify_acceptedDiscount", "uwm_form_noBulkThem", "uwm_form_noPalletsThem"]))

    # MOD-006 / MOD-007: numbers in the docs
    depot = ET.parse(mod / "placeables/depot/depot.xml").getroot()
    store = depot.find("storeData")
    price, upkeep = int(store.findtext("price")), int(store.findtext("dailyUpkeep"))
    check("MOD-006 description price $268,000 = depot.xml price", "Price: $268,000" in en_desc and price == 268000, price)
    check("MOD-006 description upkeep $268 = depot.xml dailyUpkeep", "upkeep: $268," in en_desc and upkeep == 268, upkeep)
    manager = (mod / "scripts/UWMManager.lua").read_text(encoding="utf-8")
    m = re.search(r"REJOIN_WAIT_MONTHS = (\d+)", manager)
    check("MOD-006 'can't rejoin for 6 months' = REJOIN_WAIT_MONTHS", "can't rejoin for 6 months" in en_desc
          and m is not None and m.group(1) == "6")
    check("MOD-006 'two months in a row' = suspended at the second missed month", "two months in a row" in en_desc
          and "member.missedMonths >= 2 and not member.suspended" in manager)
    readme = (mod / "README.md").read_text(encoding="utf-8")
    pallets = (mod / "scripts/UWMPallets.lua").read_text(encoding="utf-8")
    check("MOD-007 README pallet sizes 1,000 or 5,000 l = UWMPallets.SIZES", "(1,000 or" in readme and "5,000 l)" in readme
          and "UWMPallets.SIZES = {1000, 5000}" in pallets)
    # MOD-008: the version the READMEs name
    version = desc.findtext("version")
    m = re.search(r"\bVersion (\d+(?:\.\d+)+)\.", readme)
    check("MOD-008 README.md names the modDesc version", m is not None and m.group(1) == version, m and m.group(1))
    hub = (mod / "modhub" / "README.md").read_text(encoding="utf-8")
    m = re.search(r"^\| Version \| (.*?) \|$", hub, re.M)
    hub_version = ".".join(re.findall(r"`(\d+)`", m.group(1))) if m else None
    check("MOD-008 modhub/README.md's Version row = the modDesc version", hub_version == version, hub_version)

    # DEPOT-001 .. DEPOT-003
    check("DEPOT-001 placeable type uwmDepot", depot.get("type") == "uwmDepot")
    check("DEPOT-001 name and function texts", store.findtext("name") == "$l10n_uwm_depot_name"
          and texts["uwm_depot_name"] == "Community Depot"
          and store.find("functions").findtext("function") == "$l10n_uwm_depot_function" and texts.get("uwm_depot_function"))
    function_text = (texts.get("uwm_depot_function") or "").lower()
    check("DEPOT-001 the function text names slurry, manure, bulk goods and pallets",
          all(word in function_text for word in ("slurry", "manure", "bulk goods", "pallets")), function_text)
    check("DEPOT-001 brand NONE, species PLACEABLE, category sellingPoints", store.findtext("brand") == "NONE"
          and store.findtext("species") == "PLACEABLE" and store.findtext("category") == "sellingPoints")
    brush = store.find("brush")
    check("DEPOT-001 brush placeable / production / sellingPoints", brush.findtext("type") == "placeable"
          and brush.findtext("category") == "production" and brush.findtext("tab") == "sellingPoints")
    check("DEPOT-002 price 268000, upkeep 268, lifetime 1000", price == 268000 and upkeep == 268
          and store.findtext("lifetime") == "1000")
    check("DEPOT-002 can be renamed", depot.find("base").findtext("canBeRenamed") == "true")
    image = store.findtext("image")
    check("DEPOT-003 shop image store_depot ships as .dds", image == "placeables/depot/store_depot.png"
          and (mod / "placeables/depot/store_depot.dds").is_file())
    i3d_file = depot.find("base").findtext("filename")
    check("DEPOT-003 model depot.i3d", i3d_file == "placeables/depot/depot.i3d" and (mod / i3d_file).is_file())

    # DEPOT-010 / DEPOT-011 / DEPOT-014
    i3d = ET.parse(mod / i3d_file).getroot()
    resolve = i3d_nodes(i3d)
    mappings = {m.get("id"): m.get("node") for m in depot.iter("i3dMapping")}
    wrong = []
    for mid, path in mappings.items():
        try:
            node = resolve(path)
            if node.get("name") != mid:
                wrong.append(f"{mid} -> {node.get('name')}")
        except (IndexError, ValueError) as e:
            wrong.append(f"{mid}: {e}")
    check("DEPOT-010 every i3dMapping resolves to its node in depot.i3d", len(mappings) == 30 and not wrong, wrong)
    used_ids = set(re.findall(r'(?:Node|node|Trigger|Start|End|Width|Height)="([A-Za-z0-9]+)"', ET.tostring(depot, encoding="unicode")))
    used_ids |= {depot.find("uwmDepot").get("officeTrigger"), depot.find("uwmDepot").get("farmaNode")}
    unmapped = sorted(n for n in used_ids if n not in mappings)
    check("DEPOT-010 every node name depot.xml uses has a mapping", not unmapped, unmapped)
    missing_files = []
    for f in i3d.find("Files"):
        name = f.get("filename")
        if not name.startswith("$data") and not (mod / "placeables/depot" / name).is_file():
            missing_files.append(name)
    check("DEPOT-011 every file depot.i3d references exists", len(list(i3d.find("Files"))) > 10 and not missing_files, missing_files)
    triggers = {n: resolve(mappings[n]) for n in ["officeTrigger", "slurryTrigger", "manureTrigger", "siloTrigger"]}
    check("DEPOT-014 the four triggers are trigger shapes", all(t.tag == "Shape" and t.get("trigger") == "true"
                                                               for t in triggers.values()))

    # DEPOT-012 / DEPOT-013
    placement = depot.find("placement")
    check("DEPOT-012 test area", placement.find("testAreas/testArea").get("startNode") == "testAreaStart")
    check("DEPOT-012 clear area", depot.find("clearAreas/clearArea").get("startNode") == "clearAreaStart")
    lev = depot.find("leveling")
    check("DEPOT-012 leveling to asphalt, slope 75, edge 30", lev.get("requireLeveling") == "true" and lev.get("maxSlope") == "75"
          and lev.get("maxEdgeAngle") == "30" and lev.find("levelAreas/levelArea").get("groundType") == "asphalt")
    check("DEPOT-012 tip occlusion and AI update areas", depot.find("tipOcclusionUpdateAreas/tipOcclusionUpdateArea") is not None
          and depot.find("ai/updateAreas/updateArea") is not None)
    check("DEPOT-012 UNLOADING hotspot", depot.find("hotspots/hotspot").get("type") == "UNLOADING")
    markers = {m.get("node"): m.get("filename") for m in depot.iter("triggerMarker")}
    check("DEPOT-013 load markers at slurry, manure, silo; shopping marker at the office", len(markers) == 4
          and all(markers[n].endswith("markerIconLoad.i3d") for n in ["slurryMarker", "manureMarker", "siloMarker"])
          and markers["officeMarker"].endswith("markerIconShopping.i3d"))

    # DEPOT-020 .. DEPOT-022
    station = depot.find("uwmDepot/loadingStation")
    check("DEPOT-020 station node triggers, LIQUIDMANURE MANURE + BULK", station.get("node") == "triggers"
          and station.get("fillTypes") == "LIQUIDMANURE MANURE" and station.get("fillTypeCategories") == "BULK")
    loads = {t.get("triggerNode"): t for t in station.iter("loadTrigger")}
    check("DEPOT-020 slurry 1000 l/s LIQUIDMANURE", loads["slurryTrigger"].get("fillLitersPerSecond") == "1000"
          and loads["slurryTrigger"].get("fillTypes") == "LIQUIDMANURE")
    check("DEPOT-020 manure 2000 l/s MANURE", loads["manureTrigger"].get("fillLitersPerSecond") == "2000"
          and loads["manureTrigger"].get("fillTypes") == "MANURE")
    check("DEPOT-020 silo 4000 l/s BULK", loads["siloTrigger"].get("fillLitersPerSecond") == "4000"
          and loads["siloTrigger"].get("fillTypeCategories") == "BULK" and len(loads) == 3)
    places = list(depot.iter("spawnPlace"))
    check("DEPOT-021 three pallet spawn places", len(places) == 3)
    depot_lua = (mod / "scripts/UWMDepot.lua").read_text(encoding="utf-8")
    check("DEPOT-022 XML paths registered under placeable.uwmDepot",
          'basePath .. ".uwmDepot#officeTrigger"' in depot_lua and 'basePath .. ".uwmDepot#farmaNode"' in depot_lua
          and 'LoadingStation.registerXMLPaths(schema, basePath .. ".uwmDepot.loadingStation")' in depot_lua
          and 'PalletSpawner.registerXMLPaths(schema, basePath .. ".uwmDepot.palletSpawner")' in depot_lua)

    # PAGE-056: every callback named in the GUI XML exists in its controller script
    controllers = {"UWMFrame.xml": "UWMFrame", "UWMOrderDialog.xml": "UWMOrderDialog",
                   "UWMCoopDialog.xml": "UWMCoopDialog", "UWMApproveDialog.xml": "UWMApproveDialog"}
    inherited = {"onCreate", "onOpen", "onClose"}  # the game's MessageDialog / frame functions
    missing_cb = []
    for xml_name, cls in controllers.items():
        xml_text = (mod / "gui" / xml_name).read_text(encoding="utf-8")
        lua_text = (mod / "scripts/gui" / (cls + ".lua")).read_text(encoding="utf-8")
        for cb in set(re.findall(r'\bon[A-Z]\w*="(\w+)"', xml_text)):
            if cb in inherited and cb not in ("onOpen",):
                continue
            if not re.search(r"function " + cls + r"[:.]" + cb + r"\(", lua_text):
                missing_cb.append(f"{xml_name}: {cb}")
    check("PAGE-056 every callback in the GUI XML exists in its script", not missing_cb, missing_cb)

    # ORD-021: deleting an open standing order is refused with a text that names standing orders too
    check("ORD-021 uwm_error_notFinished names invoices and standing orders",
          texts.get("uwm_error_notFinished") == "Only finished invoices and standing orders can be deleted.",
          texts.get("uwm_error_notFinished"))

    # PAGE-059: the Delete finished box's text doesn't name only invoices
    frame_xml = ET.parse(mod / "gui" / "UWMFrame.xml").getroot()
    clear_texts = [e.get("text") for e in frame_xml.iter("Text") if e.get("profile") == "uwm_clearText"]
    check("PAGE-059 the Delete finished box reads 'Delete all finished'", clear_texts == ["$l10n_uwm_button_clearFinished"]
          and texts.get("uwm_button_clearFinished") == "Delete all finished", (clear_texts, texts.get("uwm_button_clearFinished")))

    # FORM-001: the four cards of the PT+ CO-OP window, their labels and what they open
    coop = ET.parse(mod / "gui" / "UWMCoopDialog.xml").getroot()
    parents = {child: parent for parent in coop.iter() for child in parent}
    cards = {}
    for e in coop.iter("Button"):
        if (e.get("id") or "").startswith("card"):
            labels = [t.get("text") for t in parents[e].iter("Text") if t.get("profile") == "uwmCoopCardLabel"]
            cards[e.get("id")] = (e.get("onClick"), labels[0] if labels else None)
    want_cards = {"cardBill": ("onClickBill", "Invoice a farm"), "cardRequest": ("onClickRequest", "Request an invoice"),
                  "cardWanted": ("onClickWanted", "Create a standing buy order"), "cardOffer": ("onClickOffer", "Create a standing sell order")}
    got_cards = {k: (v[0], texts.get((v[1] or "").replace("$l10n_", ""))) for k, v in cards.items()}
    check("FORM-001 four cards with their labels and click handlers", got_cards == want_cards, got_cards)

    return check.passed, check.failed, check.out
