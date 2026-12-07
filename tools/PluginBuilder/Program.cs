// Commonwealth Chaos Engine - plugin builder.
//
// Generates CommonwealthChaosEngine.esp and src/papyrus/CCE/Forms.psc from one table, so the
// plugin's script properties and the Papyrus declarations can never drift apart.
// Nothing from Fallout4.esm is copied into the plugin: vanilla records are only *referenced*
// by FormKey, resolved from the user's own installed master at build time.
//
// usage: PluginBuilder <Fallout4 Data dir> <out esp path> <out Forms.psc path>
using Mutagen.Bethesda;
using Mutagen.Bethesda.Fallout4;
using Mutagen.Bethesda.Plugins;
using Mutagen.Bethesda.Plugins.Records;
using Noggog;

if (args.Length < 3) { Console.Error.WriteLine("usage: PluginBuilder <DataDir> <out.esp> <Forms.psc>"); return 2; }
string dataDir = args[0], outEsp = args[1], outPsc = args[2];
const string PluginName = "CommonwealthChaosEngine.esp";
const string Tagline = "The Commonwealth doesn't revolve around you anymore.";

using var master = Fallout4Mod.CreateFromBinaryOverlay(Path.Combine(dataDir, "Fallout4.esm"), Fallout4Release.Fallout4);
var byEdid = new Dictionary<string, IMajorRecordGetter>(StringComparer.OrdinalIgnoreCase);
foreach (var rec in master.EnumerateMajorRecords())
    if (rec.EditorID is { } e) byEdid.TryAdd(e, rec);

IMajorRecordGetter Vanilla(string edid) =>
    byEdid.TryGetValue(edid, out var r) ? r : throw new Exception($"Vanilla EditorID not found in Fallout4.esm: {edid}");

var mod = new Fallout4Mod(ModKey.FromFileName(PluginName), Fallout4Release.Fallout4);
mod.ModHeader.Author = "Commonwealth Chaos Engine";
mod.ModHeader.Description = Tagline;

// ---------------------------------------------------------------- property table
// (papyrus type, property name, vanilla EditorID)
var vanillaProps = new (string Type, string Name, string Edid)[]
{
    // link keywords used by the vanilla quest-independent RE packages we drive
    ("Keyword", "RELinkTravel", "RELinkTravel"),
    ("Keyword", "RELinkOrbit", "RELinkOrbit"),
    ("Keyword", "RELinkGuard", "RELinkGuard"),
    ("Keyword", "RELinkFollow", "RELinkFollow"),
    ("Keyword", "LinkVehicle", "LinkVehicle"),
    ("Keyword", "AttachPilot", "p-AttachPilot"),
    ("Keyword", "AttachGunner", "p-AttachGunner"),
    ("Keyword", "AttachSlot1", "p-AttachSlot1"),
    ("Keyword", "AttachSlot2", "p-AttachSlot2"),
    ("Keyword", "LocTypeWorkshopSettlement", "LocTypeWorkshopSettlement"),
    ("Keyword", "LocTypeSettlement", "LocTypeSettlement"),
    // institute relay
    ("Spell", "TeleportInSpell", "TeleportInSpell"),
    ("Spell", "TeleportOutSpell", "TeleportOutSpell"),
    // factions
    ("Faction", "PlayerFaction", "PlayerFaction"),
    ("Faction", "BrotherhoodofSteelFaction", "BrotherhoodofSteelFaction"),
    ("Faction", "InstituteFaction", "InstituteFaction"),
    ("Faction", "SynthFaction", "SynthFaction"),
    ("Faction", "RaiderFaction", "RaiderFaction"),
    ("Faction", "GunnerFaction", "GunnerFaction"),
    ("Faction", "SuperMutantFaction", "SuperMutantFaction"),
    ("Faction", "MinutemenFaction", "MinutemenFaction"),
    // misc
    ("ActorValue", "Health", "Health"),
    ("Form", "XMarker", "XMarker"),
    ("WorldSpace", "Commonwealth", "Commonwealth"),
    ("Quest", "MQ102", "MQ102"),
    ("GlobalVariable", "BoSPrydwenArrived", "BoSPrydwenArrived"),
    ("GlobalVariable", "PlayerBOS_Destroyed", "PlayerBOS_Destroyed"),
    ("GlobalVariable", "PlayerInstitute_Destroyed", "PlayerInstitute_Destroyed"),
    ("GlobalVariable", "PlayerInstitute_KickedOut", "PlayerInstitute_KickedOut"),
    ("Location", "DiamondCityLocation", "DiamondCityLocation"),
    ("Location", "GoodneighborLocation", "GoodneighborLocation"),
    ("Location", "BunkerHillLocation", "BunkerHillLocation"),
    ("Location", "BostonAirportLocation", "BostonAirportLocation"),
    ("Location", "SanctuaryHillsLocation", "SanctuaryHillsLocation"),
    // aftermath / cues
    ("Form", "ExplosionFrag", "fragGrenadeExplosion"),
    ("Form", "ExplosionArtillery", "MinArtilleryExplosion"),
    ("Form", "ExplosionFlare", "FlareExplosion"),
    ("Form", "WreckVertibird", "Vertibird03"),
    ("Form", "SmokeLarge", "FXSmokeLargeClose01"),
    ("Form", "CrateAmmo", "Loot_AmmoBox"),
    ("Form", "CrateMilitary", "Loot_Prewar_TrunkMilitary_Boss"),
    ("Form", "CrateRaider", "Loot_Raider_DuffleBag_Guns"),
    // --- actor kits
    ("ActorBase", "Vertibird", "REVertibirdOrbit"),
    ("ActorBase", "BoSPilot", "LvlBoSVertibirdPilot"),
    ("ActorBase", "BoSGunner", "LvlBoSSoldierVertibirdGunner"),
    ("ActorBase", "BoSSoldier", "LvlBoSSoldier_CombatArmor_Semi"),
    ("ActorBase", "BoSSoldierAuto", "LvlBoSSoldier_CombatArmor_Auto"),
    ("ActorBase", "BoSKnightPA", "LvlBoSSoldier_PowerArmor_Auto"),
    ("ActorBase", "BoSScribe", "LvlBoSScribeField"),
    ("ActorBase", "Synth", "LvlSynth_Institute"),
    ("ActorBase", "SynthRifle", "LvlSynth_Institute_Rifle"),
    ("ActorBase", "SynthBoss", "LvlSynth_Institute_Boss"),
    ("ActorBase", "Courser", "LvlSynthCourserNoTeleport"),
    ("ActorBase", "Raider", "LvlRaider"),
    ("ActorBase", "RaiderBoss", "LvlRaiderBoss"),
    ("ActorBase", "RaiderDog", "LvlRaiderDog"),
    ("ActorBase", "RaiderPA", "LvlRaiderPowerArmor"),
    ("ActorBase", "Gunner", "LvlGunner"),
    ("ActorBase", "GunnerBoss", "LvlGunnerBoss"),
    ("ActorBase", "GunnerBrahmin", "EncBrahmin_Gunner"),
    ("ActorBase", "Mutant", "LvlSupermutantMixed"),
    ("ActorBase", "MutantBoss", "LvlSupermutantBoss"),
    ("ActorBase", "MutantHound", "LvlMutantHound"),
    ("ActorBase", "MutantSuicider", "LvlSupermutantSuicider"),
    ("ActorBase", "Behemoth", "LvlSMBehemoth"),
    ("ActorBase", "Feral", "LvlFeralGhoul"),
    ("ActorBase", "FeralGlowing", "LvlFeralGhoulGlowingOne"),
    ("ActorBase", "FeralBoss", "LvlFeralGhoulBoss"),
    ("ActorBase", "Minuteman", "LvlMinuteman"),
    ("ActorBase", "Civilian", "REFarmerNoScript"),
    ("ActorBase", "Scavenger", "LvlScavenger"),
    ("ActorBase", "PackBrahmin", "EncBrahminPack"),
    ("ActorBase", "Deathclaw", "LvlDeathclaw"),
    ("ActorBase", "DeathclawLegendary", "LvlDeathclawLegendary"),
    ("ActorBase", "YaoGuai", "LvlYaoGuai"),
    ("ActorBase", "Radscorpion", "LvlRadscorpion"),
    ("ActorBase", "MirelurkHunter", "LvlMirelurkHunter"),
    ("ActorBase", "ViciousDog", "LvlViciousDog"),
    ("ActorBase", "Radstag", "LvlRadStag"),
    ("ActorBase", "Molerat", "LvlMolerat"),
    ("ActorBase", "Bloatfly", "LvlBloatfly"),
    ("ActorBase", "Stingwing", "LvlStingwing"),
    ("ActorBase", "Radroach", "LvlRadRoach"),
    ("ActorBase", "ChildOfAtom", "LvlChildrenofAtom"),
};

// ---------------------------------------------------------------- new records
var ownProps = new List<(string Type, string Name, FormKey Key)>();

Keyword NewKeyword(string edid) { var k = mod.Keywords.AddNew(edid); ownProps.Add(("Keyword", edid, k.FormKey)); return k; }
Faction NewFaction(string edid, string name)
{
    var f = mod.Factions.AddNew(edid);
    f.Name = name;
    ownProps.Add(("Faction", edid, f.FormKey));
    return f;
}
void Relate(Faction f, FormKey target, CombatReaction r) =>
    f.Relations.Add(new Relation { Target = target.ToLink<IRelatableGetter>(), Reaction = r });
GlobalFloat NewGlobal(string edid, float value)
{
    var g = new GlobalFloat(mod.GetNextFormKey(), Fallout4Release.Fallout4) { EditorID = edid, Data = value };
    mod.Globals.Add(g);
    ownProps.Add(("GlobalVariable", edid, g.FormKey));
    return g;
}

NewKeyword("CCE_Tracked");

var playerFaction = Vanilla("PlayerFaction").FormKey;
// Truce: members are Friend to the player. Removed from a side the moment the player provokes it.
var truce = NewFaction("CCE_TruceFaction", "Chaos Engine: Operational Truce");
Relate(truce, playerFaction, CombatReaction.Friend);
// Encounter-scoped teams. Mutually hostile, friendly to themselves. Never touch vanilla faction records.
var sideA = NewFaction("CCE_SideA", "Chaos Engine: Side A");
var sideB = NewFaction("CCE_SideB", "Chaos Engine: Side B");
var sideC = NewFaction("CCE_SideC", "Chaos Engine: Side C");
var sideD = NewFaction("CCE_SideD", "Chaos Engine: Side D");
var sidesAll = new[] { sideA, sideB, sideC, sideD };
foreach (var s in sidesAll)
    foreach (var o in sidesAll)
        Relate(s, o.FormKey, s == o ? CombatReaction.Ally : CombatReaction.Enemy);
// Temporary alliance used by "Unlikely Allies".
var cease = NewFaction("CCE_CeasefireFaction", "Chaos Engine: Ceasefire");
Relate(cease, cease.FormKey, CombatReaction.Ally);

NewGlobal("CCE_Enabled", 1);
NewGlobal("CCE_Frequency", 2);      // 0 off, 1 rare, 2 normal, 3 frequent, 4 chaos
NewGlobal("CCE_MaxActors", 26);     // live encounter actors budget
NewGlobal("CCE_MaxCorpses", 30);    // tracked dead bodies before the janitor trims oldest
NewGlobal("CCE_DebugNotify", 0);    // on-screen debug notifications
NewGlobal("CCE_IgnoreStoryGate", 0);// 1 = allow before leaving Vault 111 (test characters)
NewGlobal("CCE_AutoTest", Environment.GetEnvironmentVariable("CCE_LAB_AUTOTEST") == "1" ? 1 : 0);       // 1 = run the scripted self test on next director tick
NewGlobal("CCE_ScaleCounts", 100);  // percent multiplier for troop counts

// ---- messages (developer sandbox menu; no F4SE / MCM needed)
var encounterNames = new[]
{
    "Operation Skyfall", "Green Tide", "Broken Arrow", "Feral Flood", "Territorial Dispute", "Ghost Patrol", "Apex Predator",
    "Last Stand", "Highway Robbery", "Total Anarchy", "Search and Rescue", "Gunner Convoy", "The Hunt", "Supply Drop",
    "The Cleanup Crew", "Night Terrors", "False Alarm", "Unlikely Allies", "Wasteland Wildlife", "Wasteland Exodus", "Synth Infiltration",
};
Message NewMessage(string edid, string title, string body, params string[] buttons)
{
    var m = mod.Messages.AddNew(edid);
    m.Name = title;
    m.Description = body;
    m.Flags = Message.Flag.MessageBox;
    foreach (var b in buttons) m.MenuButtons.Add(new MessageButton { Text = b });
    ownProps.Add(("Message", edid, m.FormKey));
    return m;
}
NewMessage("CCE_MenuMain", "Chaos Engine Field Controller", Tagline,
    "Trigger encounter...", "Status report", "Frequency...", "Reinforce active battle", "End encounters (withdraw)",
    "Purge everything now", "Toggle debug notices", "Toggle story gate", "Run self test", "Close");
NewMessage("CCE_MenuFreq", "Encounter Frequency", "How often should the Commonwealth get loud?",
    "Off", "Rare", "Normal", "Frequent", "Chaos", "Back");
for (int page = 0; page < 3; page++)
{
    var btn = encounterNames.Skip(page * 7).Take(7).ToList();
    btn.Add(page < 2 ? "More..." : "First page");
    btn.Add("Back");
    NewMessage($"CCE_MenuEnc{page + 1}", "Trigger Encounter", $"Page {page + 1} of 3. The encounter starts at a validated spot near you.", btn.ToArray());
}

// ---- controller item: a consumable that opens the menu (the Director listens for it being used)
var potion = mod.Ingestibles.AddNew("CCE_FieldController");
potion.Name = "Chaos Engine Field Controller";
potion.Model = new Model { File = "Props\\PipboyMiscItems\\PipboyMisc01.nif" };
potion.Weight = 0;
ownProps.Add(("Potion", "CCE_FieldController", potion.FormKey));

// ---------------------------------------------------------------- quest
var quest = mod.Quests.AddNew("CCE_Director");
quest.Name = "Commonwealth Chaos Engine";
quest.Data = new QuestData { Flags = Quest.Flag.StartGameEnabled | Quest.Flag.RunOnce, Priority = 30 };

// RefCollection aliases: each one is a "behaviour slot" carrying one vanilla, quest-independent package.
// The Director moves actors between slots and points them with linked refs.
var aliasDefs = new (string Name, string[] Packages)[]
{
    ("Travelers",  new[] { "RETravel_WeaponOut" }),        // jog to RELinkTravel ref, weapon drawn
    ("Walkers",    new[] { "RETravel" }),                  // travel to RELinkTravel ref, relaxed
    ("Holders",    new[] { "REHoldPosition" }),            // hold near RELinkGuard ref
    ("Followers",  new[] { "REFollowNPCWeaponsOut" }),     // follow RELinkFollow ref
    ("VBOrbit",    new[] { "REVertibirdOrbitPackage" }),   // orbit RELinkOrbit ref
    ("VBLand",     new[] { "REVertibirdLandPackage" }),    // land near RELinkOrbit ref
    ("VBHover",    new[] { "REVertibirdHoverPackage" }),   // hover at RELinkOrbit ref
    ("Riders",     new[] { "RETravel_WeaponOut_Ride" }),   // ride LinkVehicle ref
    ("Dismount",   new[] { "REVertibirdDismountWeaponOut" }), // leave vehicle, go to RELinkTravel ref
};
quest.Aliases = new ExtendedList<AQuestAlias>();
uint aliasId = 0;
var aliasProps = new List<(string Name, uint Id)>();
foreach (var (name, packages) in aliasDefs)
{
    // FO4 encodes a RefCollectionAlias as an ALCS marker followed by a normal reference alias.
    var marker = new QuestCollectionAlias { Collection = new ExtendedList<CollectionAlias>() };
    marker.Collection.Add(new CollectionAlias { AliasID = (int)aliasId, MaxInitialFillCount = 0 });
    quest.Aliases.Add(marker);
    var a = new QuestReferenceAlias { ID = aliasId, Name = name, PackageData = new ExtendedList<IFormLinkGetter<IPackageGetter>>() };
    a.Flags = AQuestAlias.Flag.Optional | AQuestAlias.Flag.AllowReserved | AQuestAlias.Flag.AllowDead | AQuestAlias.Flag.AllowDisabled | AQuestAlias.Flag.AllowDestroyed | AQuestAlias.Flag.AllowReuseInQuest;
    foreach (var p in packages) a.PackageData.Add(Vanilla(p).FormKey.ToLink<IPackageGetter>());
    quest.Aliases.Add(a);
    aliasProps.Add((name, aliasId));
    aliasId++;
}

// ---- VMAD: CCE:Forms (generated properties) + CCE:Director (logic)
var forms = new ScriptEntry { Name = "CCE:Forms", Flags = ScriptEntry.Flag.Local };
foreach (var (type, name, edid) in vanillaProps)
    forms.Properties.Add(new ScriptObjectProperty { Name = name, Flags = ScriptProperty.Flag.Edited, Object = Vanilla(edid).FormKey.ToLink<IFallout4MajorRecordGetter>() });
foreach (var (type, name, key) in ownProps)
    forms.Properties.Add(new ScriptObjectProperty { Name = name, Flags = ScriptProperty.Flag.Edited, Object = key.ToLink<IFallout4MajorRecordGetter>() });
foreach (var (name, id) in aliasProps)
    forms.Properties.Add(new ScriptObjectProperty { Name = name, Flags = ScriptProperty.Flag.Edited, Object = quest.FormKey.ToLink<IFallout4MajorRecordGetter>(), Alias = (short)id });

var director = new ScriptEntry { Name = "CCE:Director", Flags = ScriptEntry.Flag.Local };
quest.VirtualMachineAdapter = new QuestAdapter();
quest.VirtualMachineAdapter.Scripts.Add(forms);
quest.VirtualMachineAdapter.Scripts.Add(director);

// ---------------------------------------------------------------- write
Directory.CreateDirectory(Path.GetDirectoryName(Path.GetFullPath(outEsp))!);
mod.WriteToBinary(outEsp);
Console.WriteLine($"wrote {outEsp}  ({new FileInfo(outEsp).Length} bytes, {mod.EnumerateMajorRecords().Count()} records)");

var sb = new System.Text.StringBuilder();
sb.AppendLine("Scriptname CCE:Forms extends Quest");
sb.AppendLine("{ GENERATED by tools/PluginBuilder - do not edit. Every form the Chaos Engine touches, filled by the plugin. }");
sb.AppendLine();
sb.AppendLine("; ---- vanilla records (referenced, never modified)");
foreach (var (type, name, edid) in vanillaProps) sb.AppendLine($"{type} Property {name} Auto Const  ; {edid}");
sb.AppendLine();
sb.AppendLine("; ---- records owned by CommonwealthChaosEngine.esp");
foreach (var (type, name, key) in ownProps) sb.AppendLine($"{type} Property {name} Auto Const");
sb.AppendLine();
sb.AppendLine("; ---- behaviour slots (RefCollectionAliases on CCE_Director)");
foreach (var (name, id) in aliasProps) sb.AppendLine($"RefCollectionAlias Property {name} Auto Const");
Directory.CreateDirectory(Path.GetDirectoryName(Path.GetFullPath(outPsc))!);
File.WriteAllText(outPsc, sb.ToString());
Console.WriteLine($"wrote {outPsc}  ({vanillaProps.Length + ownProps.Count + aliasProps.Count} properties)");
return 0;
