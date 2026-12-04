# The Community Depot (DEPOT)
The building the mod adds to the shop. Every trade goes through it: buyers collect slurry, manure and bulk goods at its
load triggers and pallet goods on its pallet pad, and its office door opens the Player Trading+ page. Without a depot
on the map there is no trading (MEMB-001).

## Store data
- **DEPOT-001** depot.xml is a placeable of type `uwmDepot` named by the text `uwm_depot_name` ("Community Depot"),
  with the function text `uwm_depot_function`, brand NONE, species PLACEABLE and the shop category `sellingPoints`
  (brush: placeable, category production, tab sellingPoints). The function text names every kind of goods collected
  there: slurry, manure, bulk goods and pallets.
- **DEPOT-002** The depot costs 268,000, its daily upkeep is 268, its lifetime 1000, and it can be renamed.
- **DEPOT-003** The shop image is `placeables/depot/store_depot` (a `.dds` of that name ships) and the model is
  `placeables/depot/depot.i3d`.

## Model and placement
- **DEPOT-010** Every i3dMapping in depot.xml resolves to a node of the same name in depot.i3d.
- **DEPOT-011** Every file depot.i3d references is in the mod or in the game (`$data`).
- **DEPOT-012** Placing needs a test area and a clear area, levels the ground to asphalt (requireLeveling, max slope 75,
  max edge angle 30), updates tip occlusion and AI areas, and shows an UNLOADING map hotspot.
- **DEPOT-013** Four trigger markers show: load markers at the slurry, manure and silo triggers, and a shopping marker
  at the office.
- **DEPOT-014** The office, slurry, manure and silo triggers are trigger shapes in depot.i3d.
- **DEPOT-015** The model looks finished in the game: tank, manure pit with tip collisions on all three walls, Farma 400,
  office and pallet pad, with its open end facing the same way as the office door. [manual]

## Load triggers and pallet pad
- **DEPOT-020** The depot's loading station (node `triggers`) takes LIQUIDMANURE, MANURE and the BULK category; the
  slurry trigger loads LIQUIDMANURE at 1000 l/s, the manure trigger MANURE at 2000 l/s and the silo trigger the BULK
  category at 4000 l/s.
- **DEPOT-021** The pallet pad has three spawn places.
- **DEPOT-022** depot.xml registers `officeTrigger`, `farmaNode`, the loading station and the pallet spawner under
  `placeable.uwmDepot`.
- **DEPOT-023** On load the depot builds its loading station from depot.xml, owned by the depot and flagged as a depot
  station (PICK-001); the station's name is the depot's own name, also after the depot is renamed.
- **DEPOT-024** On the server the depot loads its pallet pad; when the pad can't be loaded a warning is logged and the
  depot has no pad. Clients have no pad.
- **DEPOT-025** The depot's load triggers are kept out of the placeable's pick objects; every other node is picked as
  the game does it.
- **DEPOT-026** The depot sends its loading station's network object with the placeable, and a client registers it
  under that id.
- **DEPOT-027** On delete the depot removes its office trigger and door prompt, deletes its loading station and releases
  the Farma 400 model.

## Farma 400
- **DEPOT-030** On load the game's Farma 400 (`$data/placeables/unia/farma/farma400/farma400.i3d`) is linked into the
  `farmaNode`; its pipe effect meshes (`pipeEffect`, `pipeEffectSmoke`) are hidden.
- **DEPOT-031** After the loading station is built, the Farma's own `loadingTrigger`, `exactFillRootNode`, `infoTrigger`
  and `aiSpline` nodes are deleted.
- **DEPOT-032** When the Farma 400 can't be loaded, an XML error is logged and the depot loads without it.

## One depot per map
- **DEPOT-040** Placed depots (after placing is finished) count, in placing order; deleted or marked-for-deletion ones
  don't. A placed or deleted depot tells the manager (MEMB-012, NET-031).
- **DEPOT-041** While a depot stands on the map, the shop refuses to sell or place another one with the text
  `uwm_warning_oneDepot`, unless the server admin allowed more (MEMB-050). When buying, the game's own refusal comes
  first; when placing, this one does.
- **DEPOT-042** The pallet pad used for new pallets is the first placed depot that has one.
- **DEPOT-043** The depot's specialization data is found under its mod name, or by its ending `.uwmDepot` when the mod
  runs under another name.

## Office door
- **DEPOT-050** When the local player walks into the office trigger, the prompt `uwm_action_openDepot` ("Open the
  Player Trading+ page") appears, and it goes when they walk out; other objects in the trigger do nothing.
- **DEPOT-051** The prompt works for players of every farm except spectators, and opens the ESC menu on the
  Player Trading+ page (PAGE-003).
