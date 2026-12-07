Scriptname CCE:Director extends Quest
{ Commonwealth Chaos Engine - the Dynamic Encounter Director.
  The Commonwealth doesn't revolve around you anymore.

  One quest script owns everything: pacing, placement, spawning, the per-encounter state
  machines, hostility/truce handling, aftermath memory and cleanup. Actors are steered with
  vanilla quest-independent packages (behaviour "slots" = RefCollectionAliases) plus linked refs. }

; =====================================================================================
; Constants
; =====================================================================================
int Property VERSION = 1 AutoReadOnly

int TIMER_DIRECTOR = 1 Const
int TIMER_PULSE = 2 Const
float DIRECTOR_INTERVAL = 20.0 Const
float PULSE_INTERVAL = 4.0 Const

int MAX_ENC = 2 Const            ; simultaneous encounters
int SIDES_PER_ENC = 4 Const
int ENC_TYPES = 21 Const

; encounter types
int T_SKYFALL = 0 Const
int T_GREENTIDE = 1 Const
int T_BROKENARROW = 2 Const
int T_FERALFLOOD = 3 Const
int T_TERRITORIAL = 4 Const
int T_GHOSTPATROL = 5 Const
int T_APEX = 6 Const
int T_LASTSTAND = 7 Const
int T_HIGHWAY = 8 Const
int T_ANARCHY = 9 Const
int T_RESCUE = 10 Const
int T_CONVOY = 11 Const
int T_HUNT = 12 Const
int T_SUPPLYDROP = 13 Const
int T_CLEANUP = 14 Const
int T_NIGHT = 15 Const
int T_FALSEALARM = 16 Const
int T_ALLIES = 17 Const
int T_WILDLIFE = 18 Const
int T_EXODUS = 19 Const
int T_INFILTRATION = 20 Const

; kits
int K_BOS = 0 Const
int K_INST = 1 Const
int K_RAIDER = 2 Const
int K_GUNNER = 3 Const
int K_MUTANT = 4 Const
int K_FERAL = 5 Const
int K_MINUTEMEN = 6 Const
int K_RIVAL = 7 Const
int K_CARAVAN = 8 Const
int K_CIVILIAN = 9 Const
int K_DEATHCLAW = 10 Const
int K_YAOGUAI = 11 Const
int K_RADSCORPION = 12 Const
int K_MIRELURK = 13 Const
int K_DOGS = 14 Const
int K_RADSTAG = 15 Const
int K_SCAVENGER = 16 Const
int K_MOLERAT = 17 Const
int K_BUGS = 18 Const
int K_ATOM = 19 Const
int K_BEHEMOTH = 20 Const
int K_ROACH = 21 Const

; phases
int PH_BUILDUP = 0 Const
int PH_FIGHT = 1 Const
int PH_AFTERMATH = 2 Const
int PH_WITHDRAW = 3 Const

; stances
int ST_ATTACK = 0 Const     ; advance on the anchor, weapons out
int ST_HOLD = 1 Const       ; hold own rally point
int ST_PASS = 2 Const       ; travel through to an exit point, relaxed
int ST_FLEE = 3 Const       ; run for the exit point

; entry styles
int EN_WALK = 0 Const
int EN_TELEPORT = 1 Const
int EN_PRESENT = 2 Const

; unit roles
int R_GRUNT = 0 Const
int R_VERTIBIRD = 1 Const
int R_CREW = 2 Const
int R_PASSENGER = 3 Const
int R_CIVILIAN = 4 Const

; behaviour slots
int SL_NONE = 0 Const
int SL_TRAVEL = 1 Const
int SL_WALK = 2 Const
int SL_HOLD = 3 Const
int SL_FOLLOW = 4 Const
int SL_ORBIT = 5 Const
int SL_LAND = 6 Const
int SL_HOVER = 7 Const
int SL_RIDE = 8 Const
int SL_DISMOUNT = 9 Const

; =====================================================================================
; State (all of it lives in the save; nothing global is modified)
; =====================================================================================
Struct Unit
  Actor ref
  int enc = -1        ; encounter slot, -1 = orphan awaiting the janitor
  int side = 0        ; 0..3 within the encounter
  int role = 0
  int slot = 0
  int mode = 0        ; role specific (vertibird: 0 flying, 1 landing to deploy, 2 deployed, 3 emergency, 4 leaving)
  int ticks = 0
  bool dead = false
  ObjectReference vehicle
EndStruct

Struct Enc
  int type = -1       ; -1 = free slot
  int phase = 0
  int pulses = 0      ; pulses since start
  int phasePulses = 0
  int step = 0        ; scripted beat counter (per type)
  int nSides = 0
  int waves = 0
  int maxWaves = 2
  int tier = 0        ; 0 minor, 1 medium, 2 major
  int variant = 0
  bool complicated = false
  bool forced = false
  int quiet = 0       ; consecutive pulses with at most one combatant side standing
  ObjectReference anchor
  ObjectReference exitMarker
  float heading = 0.0 ; direction from player to anchor at creation
EndStruct

Struct Side
  int kit = -1
  int stance = 0
  int entry = 0
  int alive = 0
  int spawned = 0
  int initial = 0
  int killedByPlayer = 0
  bool truce = false
  bool provoked = false
  bool combatant = true   ; counts for win/lose resolution
  int warnings = 0
  float angle = 0.0
  ObjectReference rally
EndStruct

Struct Prop
  ObjectReference ref
  float expires = 0.0     ; game time (days)
EndStruct

Struct Memory
  float x
  float y
  float z
  int type = -1
  int winnerKit = -1
  int loserKit = -1
  float when = 0.0
  bool used = false
EndStruct

CCE:Forms F
Actor PlayerRef
Unit[] units
Enc[] encs
Side[] sides
Prop[] props
Memory[] memories

bool initialized = false
bool busy = false
int storedVersion = 0
float lastEncounterEnd = 0.0     ; game time (days)
float lastMajorEnd = -10.0
float lastX = 0.0
float lastY = 0.0
int lastType = -1
int prevType = -1
int totalStarted = 0
int totalResolved = 0
int autoTestStep = 0
int autoTestTicks = 0
bool logOpen = false

; =====================================================================================
; Lifecycle
; =====================================================================================
Event OnQuestInit()
  Init()
EndEvent

Function Init()
  F = (Self as Quest) as CCE:Forms
  PlayerRef = Game.GetPlayer()
  If !initialized
    units = new Unit[0]
    props = new Prop[0]
    memories = new Memory[0]
    encs = new Enc[MAX_ENC]
    sides = new Side[MAX_ENC * SIDES_PER_ENC]
    int i = 0
    While i < MAX_ENC
      encs[i] = new Enc
      i += 1
    EndWhile
    i = 0
    While i < MAX_ENC * SIDES_PER_ENC
      sides[i] = new Side
      i += 1
    EndWhile
    lastEncounterEnd = Utility.GetCurrentGameTime()
    initialized = true
  EndIf
  storedVersion = VERSION
  RegisterForRemoteEvent(PlayerRef, "OnPlayerLoadGame")
  RegisterForRemoteEvent(PlayerRef, "OnItemEquipped")
  Log("Init v" + VERSION + " - " + "The Commonwealth doesn't revolve around you anymore.")
  StartTimer(DIRECTOR_INTERVAL, TIMER_DIRECTOR)
EndFunction

Event Actor.OnPlayerLoadGame(Actor akSender)
  logOpen = false
  Log("Game loaded. units=" + units.Length + " active=" + CountActive())
  ; timers persist in the save, but restart defensively in case one was lost mid-flight
  busy = false
  StartTimer(DIRECTOR_INTERVAL, TIMER_DIRECTOR)
  If CountActive() > 0
    StartTimer(PULSE_INTERVAL, TIMER_PULSE)
  EndIf
EndEvent

Event OnTimer(int aiTimerID)
  If aiTimerID == TIMER_DIRECTOR
    DirectorTick()
    StartTimer(DIRECTOR_INTERVAL, TIMER_DIRECTOR)
  ElseIf aiTimerID == TIMER_PULSE
    If !busy
      busy = true
      PulseAll()
      busy = false
    EndIf
    If CountActive() > 0
      StartTimer(PULSE_INTERVAL, TIMER_PULSE)
    EndIf
  EndIf
EndEvent

; =====================================================================================
; Logging
; =====================================================================================
Function Log(string msg)
  If !logOpen
    Debug.OpenUserLog("CCE")
    logOpen = true
  EndIf
  Debug.TraceUser("CCE", msg, 0)
  If F.CCE_DebugNotify.GetValue() > 0.0
    Debug.Notification("[CCE] " + msg)
  EndIf
EndFunction

Function Notice(string msg)
  ; player-facing, diegetic-ish messages (warnings from truce units etc.)
  Debug.Notification(msg)
  Log("NOTICE: " + msg)
EndFunction

string Function TypeName(int t)
  If t == T_SKYFALL
    Return "Operation Skyfall"
  ElseIf t == T_GREENTIDE
    Return "Green Tide"
  ElseIf t == T_BROKENARROW
    Return "Broken Arrow"
  ElseIf t == T_FERALFLOOD
    Return "Feral Flood"
  ElseIf t == T_TERRITORIAL
    Return "Territorial Dispute"
  ElseIf t == T_GHOSTPATROL
    Return "Ghost Patrol"
  ElseIf t == T_APEX
    Return "Apex Predator"
  ElseIf t == T_LASTSTAND
    Return "Last Stand"
  ElseIf t == T_HIGHWAY
    Return "Highway Robbery"
  ElseIf t == T_ANARCHY
    Return "Total Anarchy"
  ElseIf t == T_RESCUE
    Return "Search and Rescue"
  ElseIf t == T_CONVOY
    Return "Gunner Convoy"
  ElseIf t == T_HUNT
    Return "The Hunt"
  ElseIf t == T_SUPPLYDROP
    Return "Supply Drop"
  ElseIf t == T_CLEANUP
    Return "The Cleanup Crew"
  ElseIf t == T_NIGHT
    Return "Night Terrors"
  ElseIf t == T_FALSEALARM
    Return "False Alarm"
  ElseIf t == T_ALLIES
    Return "Unlikely Allies"
  ElseIf t == T_WILDLIFE
    Return "Wasteland Wildlife"
  ElseIf t == T_EXODUS
    Return "Wasteland Exodus"
  ElseIf t == T_INFILTRATION
    Return "Synth Infiltration"
  EndIf
  Return "Unknown"
EndFunction

string Function KitName(int k)
  If k == K_BOS
    Return "Brotherhood"
  ElseIf k == K_INST
    Return "Institute"
  ElseIf k == K_RAIDER
    Return "Raiders"
  ElseIf k == K_GUNNER
    Return "Gunners"
  ElseIf k == K_MUTANT
    Return "Super Mutants"
  ElseIf k == K_FERAL
    Return "Ferals"
  ElseIf k == K_MINUTEMEN
    Return "Minutemen"
  ElseIf k == K_RIVAL
    Return "Rival Raiders"
  ElseIf k == K_CARAVAN
    Return "Caravan"
  ElseIf k == K_CIVILIAN
    Return "Civilians"
  ElseIf k == K_DEATHCLAW
    Return "Deathclaw"
  ElseIf k == K_YAOGUAI
    Return "Yao Guai"
  ElseIf k == K_RADSCORPION
    Return "Radscorpions"
  ElseIf k == K_MIRELURK
    Return "Mirelurks"
  ElseIf k == K_DOGS
    Return "Wild Dogs"
  ElseIf k == K_RADSTAG
    Return "Radstags"
  ElseIf k == K_SCAVENGER
    Return "Scavengers"
  ElseIf k == K_MOLERAT
    Return "Mole Rats"
  ElseIf k == K_BUGS
    Return "Insects"
  ElseIf k == K_ATOM
    Return "Children of Atom"
  ElseIf k == K_BEHEMOTH
    Return "Behemoth"
  ElseIf k == K_ROACH
    Return "Radroaches"
  EndIf
  Return "Nobody"
EndFunction

; =====================================================================================
; Kits
; =====================================================================================
ActorBase Function KitForm(int kit, int index, int count)
  ; index 0 is the group leader slot. Returns what to spawn for the index-th member.
  int roll = Utility.RandomInt(1, 100)
  int lvl = PlayerRef.GetLevel()
  If kit == K_BOS
    If index == 0 && count >= 4 && lvl >= 12
      Return F.BoSKnightPA
    ElseIf roll <= 15
      Return F.BoSScribe
    ElseIf roll <= 55
      Return F.BoSSoldierAuto
    EndIf
    Return F.BoSSoldier
  ElseIf kit == K_INST
    If index == 0 && count >= 5 && lvl >= 20 && roll <= 35
      Return F.Courser
    ElseIf index == 0 && count >= 4
      Return F.SynthBoss
    ElseIf roll <= 40
      Return F.SynthRifle
    EndIf
    Return F.Synth
  ElseIf kit == K_RAIDER || kit == K_RIVAL
    If index == 0 && count >= 4
      Return F.RaiderBoss
    ElseIf index == 1 && count >= 6 && lvl >= 18 && roll <= 40
      Return F.RaiderPA
    ElseIf roll <= 15
      Return F.RaiderDog
    EndIf
    Return F.Raider
  ElseIf kit == K_GUNNER
    If index == 0 && count >= 4
      Return F.GunnerBoss
    EndIf
    Return F.Gunner
  ElseIf kit == K_MUTANT
    If index == 0 && count >= 4
      Return F.MutantBoss
    ElseIf roll <= 18
      Return F.MutantHound
    ElseIf roll <= 24 && lvl >= 10
      Return F.MutantSuicider
    EndIf
    Return F.Mutant
  ElseIf kit == K_FERAL
    If index == 0 && count >= 6 && lvl >= 10
      Return F.FeralGlowing
    ElseIf index == 1 && count >= 8
      Return F.FeralBoss
    EndIf
    Return F.Feral
  ElseIf kit == K_MINUTEMEN
    Return F.Minuteman
  ElseIf kit == K_CARAVAN
    If index == 0
      Return F.Civilian
    ElseIf index == 1
      Return F.PackBrahmin
    EndIf
    Return F.Scavenger
  ElseIf kit == K_CIVILIAN
    Return F.Civilian
  ElseIf kit == K_DEATHCLAW
    If lvl >= 30 && roll <= 20
      Return F.DeathclawLegendary
    EndIf
    Return F.Deathclaw
  ElseIf kit == K_YAOGUAI
    Return F.YaoGuai
  ElseIf kit == K_RADSCORPION
    Return F.Radscorpion
  ElseIf kit == K_MIRELURK
    Return F.MirelurkHunter
  ElseIf kit == K_DOGS
    Return F.ViciousDog
  ElseIf kit == K_RADSTAG
    Return F.Radstag
  ElseIf kit == K_SCAVENGER
    Return F.Scavenger
  ElseIf kit == K_MOLERAT
    Return F.Molerat
  ElseIf kit == K_BUGS
    If roll <= 50
      Return F.Bloatfly
    EndIf
    Return F.Stingwing
  ElseIf kit == K_ATOM
    Return F.ChildOfAtom
  ElseIf kit == K_BEHEMOTH
    Return F.Behemoth
  ElseIf kit == K_ROACH
    Return F.Radroach
  EndIf
  Return F.Raider
EndFunction

bool Function KitAvailable(int kit)
  ; respects how the player's story has gone
  If kit == K_BOS
    Return F.PlayerBOS_Destroyed.GetValue() < 1.0
  ElseIf kit == K_INST
    Return F.PlayerInstitute_Destroyed.GetValue() < 1.0
  EndIf
  Return true
EndFunction

bool Function KitWantsTruce(int kit)
  ; factions that have no business shooting a bystander. Real story hostility always wins.
  If kit == K_INST
    Return F.PlayerInstitute_KickedOut.GetValue() < 1.0
  ElseIf kit == K_CARAVAN || kit == K_CIVILIAN || kit == K_SCAVENGER
    Return true
  EndIf
  ; Brotherhood and Minutemen use their real factions, which already encode the player's standing.
  Return false
EndFunction

int Function RandomHostileKit(int notKit, int notKit2)
  int tries = 0
  While tries < 12
    int r = Utility.RandomInt(0, 4)
    int k = K_RAIDER
    If r == 1
      k = K_GUNNER
    ElseIf r == 2
      k = K_MUTANT
    ElseIf r == 3
      k = K_FERAL
    ElseIf r == 4
      k = K_RAIDER
    EndIf
    If k != notKit && k != notKit2
      Return k
    EndIf
    tries += 1
  EndWhile
  Return K_RAIDER
EndFunction

int Function RandomApexKit()
  int lvl = PlayerRef.GetLevel()
  int r = Utility.RandomInt(1, 100)
  If lvl >= 14 && r <= 40
    Return K_DEATHCLAW
  ElseIf r <= 65
    Return K_YAOGUAI
  ElseIf r <= 85
    Return K_RADSCORPION
  EndIf
  Return K_MIRELURK
EndFunction

Faction Function SideFaction(int sideIndex)
  If sideIndex == 0
    Return F.CCE_SideA
  ElseIf sideIndex == 1
    Return F.CCE_SideB
  ElseIf sideIndex == 2
    Return F.CCE_SideC
  EndIf
  Return F.CCE_SideD
EndFunction

; =====================================================================================
; Geometry / placement
; =====================================================================================
bool Function Snap(ObjectReference r)
  ; MoveToNearestNavmeshLocation logs "No Navmesh found, object not moved" and leaves the ref
  ; where it was when nothing walkable is nearby. Detect that by checking whether it moved.
  float x = r.GetPositionX()
  float y = r.GetPositionY()
  float z = r.GetPositionZ()
  r.MoveToNearestNavmeshLocation()
  Return r.GetPositionX() != x || r.GetPositionY() != y || r.GetPositionZ() != z
EndFunction

ObjectReference Function MakeMarker(ObjectReference origin, float angle, float dist, bool snap)
  ; snap=true guarantees the result is on walkable ground: if the offset point has no navmesh
  ; the marker falls back to the origin itself.
  ObjectReference m = origin.PlaceAtMe(F.XMarker, 1, True, False, False)
  If m == None
    Return None
  EndIf
  If dist > 0.0
    m.MoveTo(origin, dist * Math.sin(angle), dist * Math.cos(angle), 0.0, False)
  EndIf
  If snap && !Snap(m) && dist > 0.0
    ; second chance at half distance, then give up and stay on the (already valid) origin
    m.MoveTo(origin, dist * 0.5 * Math.sin(angle), dist * 0.5 * Math.cos(angle), 0.0, False)
    If !Snap(m)
      m.MoveTo(origin, 0.0, 0.0, 0.0, False)
    EndIf
  EndIf
  Return m
EndFunction

ObjectReference Function ProbeMarker(float angle, float dist)
  ; strict version for anchors: None unless the navmesh snap actually succeeded
  ObjectReference m = PlayerRef.PlaceAtMe(F.XMarker, 1, True, False, False)
  If m == None
    Return None
  EndIf
  m.MoveTo(PlayerRef, dist * Math.sin(angle), dist * Math.cos(angle), 0.0, False)
  If !Snap(m)
    m.Delete()
    Return None
  EndIf
  Return m
EndFunction

bool Function LocationAllowed(ObjectReference m)
  Location loc = m.GetCurrentLocation()
  If loc == None
    Return true
  EndIf
  If loc.HasKeyword(F.LocTypeWorkshopSettlement) || loc.HasKeyword(F.LocTypeSettlement)
    Return false
  EndIf
  If loc == F.DiamondCityLocation || loc == F.GoodneighborLocation || loc == F.BunkerHillLocation || loc == F.BostonAirportLocation
    Return false
  EndIf
  If F.DiamondCityLocation.IsChild(loc) || F.GoodneighborLocation.IsChild(loc) || F.BostonAirportLocation.IsChild(loc)
    Return false
  EndIf
  Return true
EndFunction

ObjectReference Function FindAnchor(float minDist, float maxDist, bool preferAhead)
  ; Try several bearings. A candidate is valid when the navmesh snap did not drag it far,
  ; it is not vertically absurd, and it is not inside a protected location.
  int tries = 0
  float facing = PlayerRef.GetAngleZ()
  While tries < 8
    float ang
    If preferAhead && tries < 4
      ang = facing + Utility.RandomFloat(-70.0, 70.0)
    Else
      ang = Utility.RandomFloat(0.0, 360.0)
    EndIf
    float dist = Utility.RandomFloat(minDist, maxDist)
    ObjectReference m = ProbeMarker(ang, dist)
    If m == None
      Log("Anchor rejected try=" + tries + ": no navmesh at bearing " + ang + " dist " + dist)
    Else
      float d = m.GetDistance(PlayerRef)
      float dz = Math.abs(m.GetPositionZ() - PlayerRef.GetPositionZ())
      bool ok = d >= minDist * 0.6 && d <= maxDist * 1.5 && dz < 2500.0 && !m.IsInInterior() && LocationAllowed(m)
      If ok
        Log("Anchor found try=" + tries + " bearing=" + ang + " dist=" + d + " dz=" + dz)
        Return m
      EndIf
      Log("Anchor rejected try=" + tries + " d=" + d + " dz=" + dz)
      m.Delete()
    EndIf
    tries += 1
  EndWhile
  Return None
EndFunction

float Function HeadingTo(ObjectReference from, ObjectReference to)
  ; absolute world bearing from -> to, degrees, 0 = north, clockwise
  Return from.GetAngleZ() + from.GetHeadingAngle(to)
EndFunction

; =====================================================================================
; Units
; =====================================================================================
int Function LiveCount()
  int n = 0
  int i = 0
  While i < units.Length
    If !units[i].dead && units[i].enc >= 0
      n += 1
    EndIf
    i += 1
  EndWhile
  Return n
EndFunction

int Function Budget()
  Return (F.CCE_MaxActors.GetValue() as int) - LiveCount()
EndFunction

RefCollectionAlias Function SlotAlias(int slot)
  If slot == SL_TRAVEL
    Return F.Travelers
  ElseIf slot == SL_WALK
    Return F.Walkers
  ElseIf slot == SL_HOLD
    Return F.Holders
  ElseIf slot == SL_FOLLOW
    Return F.Followers
  ElseIf slot == SL_ORBIT
    Return F.VBOrbit
  ElseIf slot == SL_LAND
    Return F.VBLand
  ElseIf slot == SL_HOVER
    Return F.VBHover
  ElseIf slot == SL_RIDE
    Return F.Riders
  ElseIf slot == SL_DISMOUNT
    Return F.Dismount
  EndIf
  Return None
EndFunction

Function SetSlot(Unit u, int slot)
  If u.ref == None
    Return
  EndIf
  If u.slot != slot
    RefCollectionAlias old = SlotAlias(u.slot)
    If old != None
      old.RemoveRef(u.ref)
    EndIf
    RefCollectionAlias fresh = SlotAlias(slot)
    If fresh != None
      fresh.AddRef(u.ref)
    EndIf
    u.slot = slot
  EndIf
  u.ref.EvaluatePackage(False)
EndFunction

Unit Function Track(Actor a, int e, int s, int role)
  Unit u = new Unit
  u.ref = a
  u.enc = e
  u.side = s
  u.role = role
  units.Add(u, 1)
  a.AddKeyword(F.CCE_Tracked)
  RegisterForRemoteEvent(a, "OnDeath")
  Side sd = sides[e * SIDES_PER_ENC + s]
  sd.alive += 1
  sd.spawned += 1
  Return u
EndFunction

Function ApplySideFactions(Actor a, int e, int s)
  Side sd = sides[e * SIDES_PER_ENC + s]
  a.AddToFaction(SideFaction(s))
  If sd.kit == K_RIVAL
    ; a rival gang is not on speaking terms with the vanilla raider faction either
    a.RemoveFromFaction(F.RaiderFaction)
  EndIf
  If sd.truce && !sd.provoked
    a.AddToFaction(F.CCE_TruceFaction)
    a.SetCrimeFaction(None)
    RegisterForHitEvent(a, PlayerRef, None, None, -1, -1, -1, -1, True)
  EndIf
EndFunction

Unit Function SpawnUnit(int e, int s, ActorBase base, ObjectReference at, float scatter, int role, bool teleportFX)
  If base == None || at == None
    Return None
  EndIf
  Actor a = at.PlaceActorAtMe(base, 4, None)
  If a == None
    Log("SpawnUnit failed for enc " + e)
    Return None
  EndIf
  If scatter > 0.0
    float ang = Utility.RandomFloat(0.0, 360.0)
    float d = Utility.RandomFloat(scatter * 0.25, scatter)
    a.MoveTo(at, d * Math.sin(ang), d * Math.cos(ang), 0.0, False)
    If !Snap(a)
      a.MoveTo(at, 0.0, 0.0, 0.0, False)
    EndIf
  EndIf
  ApplySideFactions(a, e, s)
  If teleportFX
    a.AddSpell(F.TeleportInSpell, False)
  EndIf
  Return Track(a, e, s, role)
EndFunction

Function OrderUnit(Unit u, int stance, ObjectReference target)
  ; translate a stance into a slot + linked ref
  If u == None || u.ref == None || u.dead
    Return
  EndIf
  If stance == ST_ATTACK
    u.ref.SetLinkedRef(target, F.RELinkTravel)
    SetSlot(u, SL_TRAVEL)
  ElseIf stance == ST_HOLD
    u.ref.SetLinkedRef(target, F.RELinkGuard)
    SetSlot(u, SL_HOLD)
  ElseIf stance == ST_PASS
    u.ref.SetLinkedRef(target, F.RELinkTravel)
    SetSlot(u, SL_WALK)
  ElseIf stance == ST_FLEE
    u.ref.SetLinkedRef(target, F.RELinkTravel)
    SetSlot(u, SL_TRAVEL)
  EndIf
EndFunction

Function OrderSide(int e, int s, int stance, ObjectReference target)
  int i = 0
  While i < units.Length
    Unit u = units[i]
    If u.enc == e && u.side == s && !u.dead && (u.role == R_GRUNT || u.role == R_CIVILIAN)
      OrderUnit(u, stance, target)
    EndIf
    i += 1
  EndWhile
  sides[e * SIDES_PER_ENC + s].stance = stance
EndFunction

; =====================================================================================
; Sides and groups
; =====================================================================================
int Function AddSide(int e, int kit, int stance, int entry, float angle, float dist)
  Enc en = encs[e]
  If en.nSides >= SIDES_PER_ENC
    Return -1
  EndIf
  int s = en.nSides
  en.nSides += 1
  Side sd = sides[e * SIDES_PER_ENC + s]
  sd.kit = kit
  sd.stance = stance
  sd.entry = entry
  sd.alive = 0
  sd.spawned = 0
  sd.initial = 0
  sd.killedByPlayer = 0
  sd.truce = KitWantsTruce(kit)
  sd.provoked = false
  sd.combatant = true
  sd.warnings = 0
  sd.angle = angle
  sd.rally = MakeMarker(en.anchor, angle, dist, true)
  Return s
EndFunction

int Function ScaleCount(int n)
  int scaled = Math.Floor((n as float) * F.CCE_ScaleCounts.GetValue() / 100.0 + 0.5)
  If scaled < 1
    scaled = 1
  EndIf
  Return scaled
EndFunction

int Function SpawnGroup(int e, int s, int count, bool isReinforcement)
  ; spawn `count` members of side s using its kit, entry style and stance
  Enc en = encs[e]
  Side sd = sides[e * SIDES_PER_ENC + s]
  count = ScaleCount(count)
  int room = Budget()
  If count > room
    count = room
  EndIf
  If count <= 0
    Log("SpawnGroup: no budget for " + KitName(sd.kit))
    Return 0
  EndIf
  ObjectReference at = sd.rally
  bool fx = false
  float scatter = 350.0
  If sd.entry == EN_TELEPORT
    at = en.anchor
    If sd.stance == ST_HOLD || sd.stance == ST_PASS
      at = sd.rally
    EndIf
    fx = true
    scatter = 900.0
  ElseIf sd.entry == EN_PRESENT
    scatter = 450.0
  EndIf
  int made = 0
  int i = 0
  While i < count
    int idx = i
    If isReinforcement
      idx = i + 2   ; reinforcements never bring another leader
    EndIf
    int role = R_GRUNT
    If sd.kit == K_CIVILIAN
      role = R_CIVILIAN
    EndIf
    Unit u = SpawnUnit(e, s, KitForm(sd.kit, idx, count), at, scatter, role, fx)
    If u != None
      made += 1
      ObjectReference target = en.anchor
      If sd.stance == ST_HOLD
        target = sd.rally
      ElseIf sd.stance == ST_PASS || sd.stance == ST_FLEE
        target = en.exitMarker
      EndIf
      OrderUnit(u, sd.stance, target)
      If fx
        Utility.Wait(Utility.RandomFloat(0.15, 0.5))
      EndIf
    EndIf
    i += 1
  EndWhile
  If !isReinforcement
    sd.initial += made
  EndIf
  Log("Spawned " + made + " " + KitName(sd.kit) + " (side " + s + ", enc " + e + ", reinforcement=" + isReinforcement + ")")
  Return made
EndFunction

; ----- vertibirds ---------------------------------------------------------------------
Unit Function SpawnVertibird(int e, int s, float angle, int passengers)
  ; A real, flying, destructible vertibird with pilot and door gunner, orbiting the anchor.
  Enc en = encs[e]
  If Budget() < 3 + passengers
    Return None
  EndIf
  ObjectReference start = MakeMarker(en.anchor, angle, 7000.0, false)
  If start == None
    Return None
  EndIf
  Actor vb = start.PlaceActorAtMe(F.Vertibird, 4, None)
  If vb == None
    start.Delete()
    Return None
  EndIf
  vb.MoveTo(start, 0.0, 0.0, 2200.0, True)
  vb.AddToFaction(SideFaction(s))
  vb.SetLinkedRef(en.anchor, F.RELinkOrbit)
  Unit bird = Track(vb, e, s, R_VERTIBIRD)
  SetSlot(bird, SL_ORBIT)

  SpawnRider(e, s, vb, F.BoSPilot, F.AttachPilot, R_CREW)
  SpawnRider(e, s, vb, F.BoSGunner, F.AttachGunner, R_CREW)
  If passengers >= 1
    SpawnRider(e, s, vb, F.BoSSoldierAuto, F.AttachSlot1, R_PASSENGER)
  EndIf
  If passengers >= 2
    SpawnRider(e, s, vb, F.BoSSoldier, F.AttachSlot2, R_PASSENGER)
  EndIf
  start.Delete()
  Log("Vertibird airborne for enc " + e + " passengers=" + passengers)
  Return bird
EndFunction

Unit Function SpawnRider(int e, int s, Actor vehicle, ActorBase base, Keyword seat, int role)
  Actor a = vehicle.PlaceActorAtMe(base, 4, None)
  If a == None
    Return None
  EndIf
  a.AddKeyword(seat)
  a.SetLinkedRef(vehicle, F.LinkVehicle)
  ApplySideFactions(a, e, s)
  Unit u = Track(a, e, s, role)
  u.vehicle = vehicle
  SetSlot(u, SL_RIDE)
  Return u
EndFunction

Function VertibirdPulse(int e, Unit bird)
  ; state: 0 orbiting, 1 landing to deploy, 2 deployed (orbiting again), 3 emergency landing, 4 leaving
  Enc en = encs[e]
  Actor vb = bird.ref
  If vb == None || bird.dead
    Return
  EndIf
  bird.ticks += 1
  float hp = vb.GetValuePercentage(F.Health)
  If en.pulses % 3 == 0
    Log("VB enc " + e + " mode=" + bird.mode + " slot=" + bird.slot + " flying=" + vb.IsFlying() + " loaded=" + vb.Is3DLoaded() + " hp=" + hp + " alt=" + (vb.GetPositionZ() - en.anchor.GetPositionZ()) + " distAnchor=" + vb.GetDistance(en.anchor) + " combat=" + vb.IsInCombat() + " riders=" + RidersAboard(e, bird))
  EndIf
  If bird.mode != 3 && bird.mode != 4 && hp < 0.35
    ; Emergency landing: put it down and let the crew fight for the wreck.
    bird.mode = 3
    bird.ticks = 0
    SetSlot(bird, SL_LAND)
    Log("Vertibird taking heavy damage (" + hp + ") - emergency landing")
    Return
  EndIf
  If bird.mode == 1 || bird.mode == 3
    bool down = !vb.IsFlying() || bird.ticks >= 10
    If down
      DismountRiders(e, bird, bird.mode == 3)
      If bird.mode == 1
        bird.mode = 2
        bird.ticks = 0
      EndIf
    EndIf
  ElseIf bird.mode == 2
    If bird.ticks == 4
      SetSlot(bird, SL_ORBIT)    ; back into the air to give fire support
    EndIf
  EndIf
EndFunction

int Function RidersAboard(int e, Unit bird)
  int n = 0
  int i = 0
  While i < units.Length
    Unit u = units[i]
    If u.enc == e && u.vehicle == bird.ref && !u.dead && u.ref.IsOnMount()
      n += 1
    EndIf
    i += 1
  EndWhile
  Return n
EndFunction

Function DismountRiders(int e, Unit bird, bool everyone)
  Enc en = encs[e]
  int i = 0
  While i < units.Length
    Unit u = units[i]
    If u.enc == e && u.vehicle == bird.ref && !u.dead && u.slot == SL_RIDE
      If u.role == R_PASSENGER || everyone
        u.ref.SetLinkedRef(en.anchor, F.RELinkTravel)
        SetSlot(u, SL_DISMOUNT)
        u.mode = 1
        u.ticks = 0
      EndIf
    EndIf
    i += 1
  EndWhile
EndFunction

Function OrderVertibirdsDeploy(int e, int maxBirds)
  int sent = 0
  int i = 0
  While i < units.Length && sent < maxBirds
    Unit u = units[i]
    If u.enc == e && u.role == R_VERTIBIRD && !u.dead && u.mode == 0
      u.mode = 1
      u.ticks = 0
      SetSlot(u, SL_LAND)
      sent += 1
    EndIf
    i += 1
  EndWhile
  If sent > 0
    Log("Vertibird ordered to deploy troops (enc " + e + ")")
  EndIf
EndFunction

; =====================================================================================
; Props / cues
; =====================================================================================
ObjectReference Function AddProp(ObjectReference at, Form what, float hoursToLive, float zOffset)
  If what == None || at == None
    Return None
  EndIf
  ObjectReference p = at.PlaceAtMe(what, 1, False, False, False)
  If p == None
    Return None
  EndIf
  If zOffset != 0.0
    p.MoveTo(at, 0.0, 0.0, zOffset, False)
  EndIf
  Prop pr = new Prop
  pr.ref = p
  pr.expires = Utility.GetCurrentGameTime() + hoursToLive / 24.0
  props.Add(pr, 1)
  Return p
EndFunction

Function Boom(ObjectReference at, Form explosion, float scatter)
  ; a distant audible / visible cue. Explosions are placed, play, and clean themselves up.
  If at == None || explosion == None
    Return
  EndIf
  ObjectReference m = MakeMarker(at, Utility.RandomFloat(0.0, 360.0), scatter, false)
  If m != None
    m.PlaceAtMe(explosion, 1, False, False, True)
    m.Delete()
  EndIf
EndFunction

; =====================================================================================
; Director: when and what
; =====================================================================================
int Function CountActive()
  int n = 0
  int i = 0
  While i < MAX_ENC
    If encs[i].type >= 0
      n += 1
    EndIf
    i += 1
  EndWhile
  Return n
EndFunction

int Function FreeSlot()
  int i = 0
  While i < MAX_ENC
    If encs[i].type < 0
      Return i
    EndIf
    i += 1
  EndWhile
  Return -1
EndFunction

bool Function PlayerEligible(bool verbose)
  string why = ""
  If PlayerRef.IsInInterior()
    why = "interior"
  ElseIf PlayerRef.GetWorldSpace() != F.Commonwealth
    why = "not in the Commonwealth worldspace"
  ElseIf F.CCE_IgnoreStoryGate.GetValue() < 1.0 && !F.MQ102.IsCompleted()
    why = "player has not left Vault 111 yet (story gate)"
  ElseIf PlayerRef.IsInScene() || PlayerRef.IsInDialogueWithPlayer()
    why = "in a scene"
  ElseIf PlayerRef.IsOnMount()
    why = "riding a vehicle"
  ElseIf !LocationAllowed(PlayerRef)
    why = "protected location"
  EndIf
  If why != ""
    If verbose
      Log("Player not eligible: " + why)
    EndIf
    Return false
  EndIf
  Return true
EndFunction

float Function CooldownHours(int preset)
  ; game hours. At the default timescale (20) one real minute is 20 game minutes.
  If preset <= 1
    Return 6.0
  ElseIf preset == 2
    Return 3.0
  ElseIf preset == 3
    Return 1.5
  EndIf
  Return 0.35
EndFunction

float Function PeakChance(int preset)
  ; per director tick (20 s) once the ramp is complete
  If preset <= 1
    Return 0.04
  ElseIf preset == 2
    Return 0.06
  ElseIf preset == 3
    Return 0.10
  EndIf
  Return 0.30
EndFunction

Function DirectorTick()
  If F == None
    Init()
  EndIf
  Janitor()
  If F.CCE_AutoTest.GetValue() > 0.0
    AutoTestTick()
    Return
  EndIf
  If F.CCE_Enabled.GetValue() < 1.0
    Return
  EndIf
  int preset = F.CCE_Frequency.GetValue() as int
  If preset <= 0 || CountActive() > 0
    Return
  EndIf
  If !PlayerEligible(false)
    Return
  EndIf
  float now = Utility.GetCurrentGameTime()
  float hours = (now - lastEncounterEnd) * 24.0
  float cd = CooldownHours(preset)
  If hours < cd
    Return
  EndIf
  ; the world should not perform for a player who is standing still
  float dx = PlayerRef.GetPositionX() - lastX
  float dy = PlayerRef.GetPositionY() - lastY
  If preset < 4 && Math.sqrt(dx * dx + dy * dy) < 2500.0
    Return
  EndIf
  float ramp = (hours - cd) / cd
  If ramp > 1.0
    ramp = 1.0
  EndIf
  float p = PeakChance(preset) * ramp
  If Utility.RandomFloat(0.0, 1.0) > p
    Return
  EndIf
  int type = PickType(now)
  If type >= 0
    StartEncounter(type, false)
  EndIf
EndFunction

int Function TierOf(int t)
  If t == T_SKYFALL || t == T_ANARCHY
    Return 2
  ElseIf t == T_GREENTIDE || t == T_BROKENARROW || t == T_FERALFLOOD || t == T_LASTSTAND || t == T_APEX || t == T_RESCUE || t == T_CONVOY || t == T_SUPPLYDROP || t == T_ALLIES || t == T_INFILTRATION
    Return 1
  EndIf
  Return 0
EndFunction

bool Function IsNight()
  float t = Utility.GetCurrentGameTime()
  float hour = (t - Math.Floor(t)) * 24.0
  Return hour >= 21.0 || hour < 5.0
EndFunction

Memory Function FreshMemory(float maxAgeHours, float minDist, float maxDist)
  float now = Utility.GetCurrentGameTime()
  int i = memories.Length - 1
  While i >= 0
    Memory m = memories[i]
    If !m.used && (now - m.when) * 24.0 <= maxAgeHours
      float dx = PlayerRef.GetPositionX() - m.x
      float dy = PlayerRef.GetPositionY() - m.y
      float d = Math.sqrt(dx * dx + dy * dy)
      If d >= minDist && d <= maxDist
        Return m
      EndIf
    EndIf
    i -= 1
  EndWhile
  Return None
EndFunction

float Function TypeWeight(int t, float now)
  int lvl = PlayerRef.GetLevel()
  float w = 1.0
  int tier = TierOf(t)
  If tier == 0
    w = 5.5
  ElseIf tier == 1
    w = 3.0
  Else
    w = 1.2
    ; major engagements stay special: a much longer private cooldown
    If (now - lastMajorEnd) * 24.0 < CooldownHours(F.CCE_Frequency.GetValue() as int) * 4.0
      Return 0.0
    EndIf
  EndIf
  If t == T_SKYFALL
    If !KitAvailable(K_BOS) || !KitAvailable(K_INST)
      Return 0.0
    EndIf
  ElseIf t == T_BROKENARROW || t == T_SUPPLYDROP
    If !KitAvailable(K_BOS) || F.BoSPrydwenArrived.GetValue() < 1.0
      Return 0.0
    EndIf
  ElseIf t == T_RESCUE
    If !KitAvailable(K_BOS)
      Return 0.0
    EndIf
  ElseIf t == T_GHOSTPATROL || t == T_INFILTRATION
    If !KitAvailable(K_INST)
      Return 0.0
    EndIf
  ElseIf t == T_NIGHT
    If !IsNight()
      Return 0.0
    EndIf
    w = w * 2.0
  ElseIf t == T_CLEANUP
    ; the Domino Effect: only when there is a recent battlefield to pick over
    If FreshMemory(8.0, 2500.0, 9000.0) == None
      Return 0.0
    EndIf
    w = w * 3.0
  ElseIf t == T_APEX || t == T_ALLIES
    If lvl < 8
      Return 0.0
    EndIf
  ElseIf t == T_ANARCHY
    If lvl < 10
      Return 0.0
    EndIf
  EndIf
  Weather sky = Weather.GetCurrentWeather()
  If sky != None && sky.GetClassification() == 2
    ; rain: the dead walk and the wildlife is restless
    If t == T_FERALFLOOD || t == T_NIGHT || t == T_WILDLIFE
      w = w * 1.6
    EndIf
  EndIf
  If t == lastType
    w = w * 0.1
  ElseIf t == prevType
    w = w * 0.4
  EndIf
  Return w
EndFunction

int Function PickType(float now)
  float[] weights = new float[ENC_TYPES]
  float total = 0.0
  int t = 0
  While t < ENC_TYPES
    weights[t] = TypeWeight(t, now)
    total += weights[t]
    t += 1
  EndWhile
  If total <= 0.0
    Return -1
  EndIf
  float roll = Utility.RandomFloat(0.0, total)
  t = 0
  While t < ENC_TYPES
    roll -= weights[t]
    If roll <= 0.0 && weights[t] > 0.0
      Return t
    EndIf
    t += 1
  EndWhile
  Return T_TERRITORIAL
EndFunction

; =====================================================================================
; Encounter creation
; =====================================================================================
bool Function StartEncounter(int type, bool forced)
  int e = FreeSlot()
  If e < 0
    Log("StartEncounter: no free encounter slot")
    Return false
  EndIf
  If !forced && !PlayerEligible(true)
    Return false
  EndIf
  If PlayerRef.IsInInterior()
    Log("StartEncounter: refused, player is indoors")
    Return false
  EndIf
  int tier = TierOf(type)
  float minD = 3000.0
  float maxD = 4600.0
  If tier == 2
    minD = 3800.0
    maxD = 5200.0
  EndIf
  ObjectReference anchor
  Memory site = None
  If type == T_CLEANUP
    site = FreshMemory(8.0, 1500.0, 9000.0)
  EndIf
  If site != None
    anchor = PlayerRef.PlaceAtMe(F.XMarker, 1, True, False, False)
    anchor.SetPosition(site.x, site.y, site.z)
    Snap(anchor)
    site.used = true
  Else
    anchor = FindAnchor(minD, maxD, true)
  EndIf
  If anchor == None
    Log("StartEncounter: no valid anchor for " + TypeName(type))
    Return false
  EndIf
  Enc en = encs[e]
  en.type = type
  en.phase = PH_BUILDUP
  en.pulses = 0
  en.phasePulses = 0
  en.step = 0
  en.nSides = 0
  en.waves = 0
  en.maxWaves = 1 + tier
  en.tier = tier
  en.variant = 0
  en.complicated = false
  en.forced = forced
  en.quiet = 0
  en.anchor = anchor
  en.heading = HeadingTo(PlayerRef, anchor)
  ; exit point: onward, away from the player
  en.exitMarker = MakeMarker(anchor, en.heading + Utility.RandomFloat(-50.0, 50.0), 5500.0, true)
  totalStarted += 1
  Log("=== START enc " + e + ": " + TypeName(type) + " (tier " + tier + ", forced=" + forced + ") at distance " + anchor.GetDistance(PlayerRef))
  Setup(e)
  prevType = lastType
  lastType = type
  StartTimer(PULSE_INTERVAL, TIMER_PULSE)
  Return true
EndFunction

float Function Flank(Enc en, float offset)
  ; bearing (from the anchor) for a side entering `offset` degrees around from the player's side
  Return en.heading + 180.0 + offset
EndFunction

Function Setup(int e)
  Enc en = encs[e]
  int t = en.type
  int s
  int s2
  int s3
  If t == T_SKYFALL
    If F.BoSPrydwenArrived.GetValue() >= 1.0 || en.forced
      en.variant = 0     ; air assault
      s = AddSide(e, K_BOS, ST_ATTACK, EN_WALK, Flank(en, 90.0), 1800.0)
      int birds = Utility.RandomInt(2, 3)
      int b = 0
      While b < birds
        int pax = 0
        If b == 0
          pax = 2
        ElseIf b == 1
          pax = Utility.RandomInt(0, 2)
        EndIf
        SpawnVertibird(e, s, Flank(en, 60.0 + 50.0 * b), pax)
        b += 1
      EndWhile
      sides[e * SIDES_PER_ENC + s].initial = sides[e * SIDES_PER_ENC + s].alive
    Else
      en.variant = 1     ; no Prydwen yet: a Brotherhood recon squad on foot
      s = AddSide(e, K_BOS, ST_PASS, EN_WALK, Flank(en, 100.0), 2200.0)
      SpawnGroup(e, s, Utility.RandomInt(3, 4), false)
    EndIf
    ; the Institute arrives later, see Beat()
    s2 = AddSide(e, K_INST, ST_ATTACK, EN_TELEPORT, Flank(en, -90.0), 900.0)
    en.maxWaves = 3
  ElseIf t == T_GREENTIDE
    int defender = K_GUNNER
    int r = Utility.RandomInt(0, 2)
    If r == 1
      defender = K_RAIDER
    ElseIf r == 2 && KitAvailable(K_BOS)
      defender = K_BOS
    EndIf
    s = AddSide(e, defender, ST_HOLD, EN_PRESENT, 0.0, 0.0)
    SpawnGroup(e, s, Utility.RandomInt(4, 5), false)
    s2 = AddSide(e, K_MUTANT, ST_ATTACK, EN_WALK, Flank(en, Utility.RandomFloat(60.0, 120.0)), 2400.0)
    SpawnGroup(e, s2, Utility.RandomInt(4, 6), false)
    AddProp(en.anchor, F.CrateMilitary, 6.0, 0.0)
  ElseIf t == T_BROKENARROW
    AddProp(en.anchor, F.WreckVertibird, 12.0, 0.0)
    AddProp(en.anchor, F.SmokeLarge, 3.0, 60.0)
    Boom(en.anchor, F.ExplosionFrag, 200.0)
    s = AddSide(e, K_BOS, ST_HOLD, EN_PRESENT, 0.0, 0.0)
    SpawnGroup(e, s, Utility.RandomInt(2, 3), false)
    SpawnUnit(e, s, F.BoSPilot, en.anchor, 300.0, R_GRUNT, false)
    OrderSide(e, s, ST_HOLD, en.anchor)
    s2 = AddSide(e, RandomHostileKit(-1, -1), ST_ATTACK, EN_WALK, Flank(en, Utility.RandomFloat(40.0, 140.0)), 2600.0)
    SpawnGroup(e, s2, Utility.RandomInt(4, 6), false)
    en.maxWaves = 2
  ElseIf t == T_FERALFLOOD
    int victim = K_SCAVENGER
    int r2 = Utility.RandomInt(0, 4)
    If r2 == 1
      victim = K_MINUTEMEN
    ElseIf r2 == 2
      victim = K_RAIDER
    ElseIf r2 == 3
      victim = K_GUNNER
    ElseIf r2 == 4
      victim = K_CARAVAN
    EndIf
    s = AddSide(e, victim, ST_HOLD, EN_PRESENT, 0.0, 0.0)
    SpawnGroup(e, s, Utility.RandomInt(3, 5), false)
    s2 = AddSide(e, K_FERAL, ST_ATTACK, EN_WALK, Flank(en, Utility.RandomFloat(50.0, 130.0)), 2200.0)
    SpawnGroup(e, s2, Utility.RandomInt(5, 8), false)
    en.maxWaves = 3
  ElseIf t == T_TERRITORIAL
    s = AddSide(e, K_RAIDER, ST_HOLD, EN_PRESENT, 0.0, 0.0)
    SpawnGroup(e, s, Utility.RandomInt(3, 5), false)
    s2 = AddSide(e, K_RIVAL, ST_ATTACK, EN_WALK, Flank(en, Utility.RandomFloat(60.0, 120.0)), 2300.0)
    SpawnGroup(e, s2, Utility.RandomInt(3, 5), false)
    AddProp(en.anchor, F.CrateRaider, 6.0, 0.0)
  ElseIf t == T_GHOSTPATROL
    s = AddSide(e, K_INST, ST_PASS, EN_TELEPORT, 0.0, 0.0)
    SpawnGroup(e, s, Utility.RandomInt(3, 4), false)
    If Utility.RandomInt(1, 100) <= 25
      s2 = AddSide(e, RandomHostileKit(-1, -1), ST_ATTACK, EN_WALK, Flank(en, Utility.RandomFloat(70.0, 110.0)), 2600.0)
      SpawnGroup(e, s2, Utility.RandomInt(3, 4), false)
    EndIf
  ElseIf t == T_APEX || t == T_ALLIES
    int ka = K_RAIDER
    int kb = K_GUNNER
    If Utility.RandomInt(0, 1) == 1
      ka = K_GUNNER
      kb = K_MUTANT
    EndIf
    s = AddSide(e, ka, ST_HOLD, EN_PRESENT, 0.0, 0.0)
    SpawnGroup(e, s, Utility.RandomInt(3, 4), false)
    s2 = AddSide(e, kb, ST_ATTACK, EN_WALK, Flank(en, 90.0), 1800.0)
    SpawnGroup(e, s2, Utility.RandomInt(3, 4), false)
    ; the predator shows up later, see Beat()
  ElseIf t == T_LASTSTAND
    s = AddSide(e, K_MINUTEMEN, ST_HOLD, EN_PRESENT, 0.0, 0.0)
    SpawnGroup(e, s, Utility.RandomInt(3, 4), false)
    int c = 0
    int civs = Utility.RandomInt(2, 3)
    While c < civs && Budget() > 0
      Unit cu = SpawnUnit(e, s, F.Civilian, en.anchor, 250.0, R_CIVILIAN, false)
      OrderUnit(cu, ST_HOLD, en.anchor)
      c += 1
    EndWhile
    s2 = AddSide(e, RandomHostileKit(-1, -1), ST_ATTACK, EN_WALK, Flank(en, Utility.RandomFloat(50.0, 130.0)), 2500.0)
    SpawnGroup(e, s2, Utility.RandomInt(5, 7), false)
    en.maxWaves = 3
  ElseIf t == T_HIGHWAY
    s = AddSide(e, K_CARAVAN, ST_PASS, EN_WALK, Flank(en, 100.0), 2200.0)
    SpawnGroup(e, s, Utility.RandomInt(4, 5), false)
    int robber = K_RAIDER
    If Utility.RandomInt(0, 2) == 0
      robber = K_GUNNER
    EndIf
    s2 = AddSide(e, robber, ST_HOLD, EN_PRESENT, 0.0, 0.0)
    SpawnGroup(e, s2, Utility.RandomInt(3, 5), false)
  ElseIf t == T_ANARCHY
    int k1 = RandomHostileKit(-1, -1)
    int k2 = RandomHostileKit(k1, -1)
    int k3 = RandomHostileKit(k1, k2)
    If Utility.RandomInt(0, 1) == 1 && KitAvailable(K_BOS)
      k3 = K_BOS
    EndIf
    s = AddSide(e, k1, ST_ATTACK, EN_WALK, Flank(en, 60.0), 2300.0)
    SpawnGroup(e, s, Utility.RandomInt(4, 5), false)
    s2 = AddSide(e, k2, ST_ATTACK, EN_WALK, Flank(en, 180.0), 2300.0)
    SpawnGroup(e, s2, Utility.RandomInt(4, 5), false)
    s3 = AddSide(e, k3, ST_ATTACK, EN_WALK, Flank(en, -60.0), 2300.0)
    SpawnGroup(e, s3, Utility.RandomInt(4, 5), false)
    en.maxWaves = 3
  ElseIf t == T_RESCUE
    ; the missing patrol: already dead when anyone gets there
    int threat = RandomApexKit()
    If Utility.RandomInt(0, 2) == 0
      threat = K_MUTANT
    EndIf
    s = AddSide(e, threat, ST_HOLD, EN_PRESENT, 0.0, 0.0)
    If threat == K_MUTANT
      SpawnGroup(e, s, Utility.RandomInt(4, 5), false)
    Else
      SpawnGroup(e, s, 1, false)
    EndIf
    s2 = AddSide(e, K_BOS, ST_ATTACK, EN_WALK, Flank(en, Utility.RandomFloat(60.0, 120.0)), 2500.0)
    int dead = 0
    While dead < 3 && Budget() > 0
      Unit body = SpawnUnit(e, s2, F.BoSSoldier, en.anchor, 350.0, R_GRUNT, false)
      If body != None
        body.ref.KillSilent(None)
      EndIf
      dead += 1
    EndWhile
    sides[e * SIDES_PER_ENC + s2].spawned = 0
    ; the rescue team arrives in Beat()
  ElseIf t == T_CONVOY
    s = AddSide(e, K_GUNNER, ST_PASS, EN_WALK, Flank(en, 110.0), 2200.0)
    SpawnGroup(e, s, Utility.RandomInt(4, 6), false)
    Unit br = SpawnUnit(e, s, F.GunnerBrahmin, sides[e * SIDES_PER_ENC + s].rally, 200.0, R_CIVILIAN, false)
    OrderUnit(br, ST_PASS, en.exitMarker)
    If Utility.RandomInt(1, 100) <= 65
      int raider = RandomHostileKit(K_GUNNER, -1)
      s2 = AddSide(e, raider, ST_ATTACK, EN_WALK, Flank(en, -80.0), 2000.0)
      SpawnGroup(e, s2, Utility.RandomInt(4, 5), false)
    EndIf
  ElseIf t == T_HUNT
    int prey = RandomApexKit()
    s = AddSide(e, prey, ST_HOLD, EN_PRESENT, 0.0, 0.0)
    SpawnGroup(e, s, 1, false)
    int hunter = K_GUNNER
    int r3 = Utility.RandomInt(0, 3)
    If r3 == 1
      hunter = K_MINUTEMEN
    ElseIf r3 == 2 && KitAvailable(K_BOS)
      hunter = K_BOS
    ElseIf r3 == 3
      hunter = K_RAIDER
    EndIf
    s2 = AddSide(e, hunter, ST_ATTACK, EN_WALK, Flank(en, Utility.RandomFloat(60.0, 120.0)), 2300.0)
    SpawnGroup(e, s2, Utility.RandomInt(3, 5), false)
  ElseIf t == T_SUPPLYDROP
    s = AddSide(e, K_BOS, ST_HOLD, EN_WALK, Flank(en, 90.0), 400.0)
    SpawnVertibird(e, s, Flank(en, 80.0), 2)
    sides[e * SIDES_PER_ENC + s].initial = sides[e * SIDES_PER_ENC + s].alive
    If Utility.RandomInt(1, 100) <= 65
      s2 = AddSide(e, RandomHostileKit(-1, -1), ST_ATTACK, EN_WALK, Flank(en, -90.0), 2800.0)
      ; they only move once they have seen the drop, see Beat()
    EndIf
  ElseIf t == T_CLEANUP
    int crew = K_SCAVENGER
    int r4 = Utility.RandomInt(0, 3)
    If r4 == 1
      crew = K_GUNNER
    ElseIf r4 == 2 && KitAvailable(K_BOS)
      crew = K_BOS
    ElseIf r4 == 3 && KitAvailable(K_INST)
      crew = K_INST
    EndIf
    int entry = EN_WALK
    If crew == K_INST
      entry = EN_TELEPORT
    EndIf
    s = AddSide(e, crew, ST_ATTACK, entry, Flank(en, Utility.RandomFloat(60.0, 120.0)), 2000.0)
    SpawnGroup(e, s, Utility.RandomInt(3, 4), false)
    AddProp(en.anchor, F.CrateAmmo, 6.0, 0.0)
  ElseIf t == T_NIGHT
    int r5 = Utility.RandomInt(0, 3)
    en.variant = r5
    If r5 == 0
      s = AddSide(e, K_FERAL, ST_ATTACK, EN_WALK, Flank(en, 180.0), 600.0)
      SpawnGroup(e, s, Utility.RandomInt(6, 8), false)
    ElseIf r5 == 1
      s = AddSide(e, K_ATOM, ST_PASS, EN_WALK, Flank(en, 100.0), 1800.0)
      SpawnGroup(e, s, Utility.RandomInt(4, 5), false)
    ElseIf r5 == 2
      s = AddSide(e, K_BUGS, ST_ATTACK, EN_WALK, Flank(en, 180.0), 500.0)
      SpawnGroup(e, s, Utility.RandomInt(4, 6), false)
    Else
      s = AddSide(e, RandomApexKit(), ST_PASS, EN_WALK, Flank(en, 120.0), 1500.0)
      SpawnGroup(e, s, 1, false)
    EndIf
  ElseIf t == T_FALSEALARM
    int r6 = Utility.RandomInt(0, 3)
    en.variant = r6
    If r6 == 0
      ; someone is having a very loud afternoon: scavengers blowing things up for fun
      s = AddSide(e, K_SCAVENGER, ST_HOLD, EN_PRESENT, 0.0, 0.0)
      SpawnGroup(e, s, Utility.RandomInt(2, 3), false)
    ElseIf r6 == 1
      ; the terrifying horde turns out to be radroaches
      s = AddSide(e, K_ROACH, ST_ATTACK, EN_WALK, Flank(en, 180.0), 400.0)
      SpawnGroup(e, s, Utility.RandomInt(5, 7), false)
    ElseIf r6 == 2
      ; a signal flare, and under it one extremely calm brahmin
      s = AddSide(e, K_CIVILIAN, ST_HOLD, EN_PRESENT, 0.0, 0.0)
      Unit cow = SpawnUnit(e, s, F.PackBrahmin, en.anchor, 100.0, R_CIVILIAN, false)
      OrderUnit(cow, ST_HOLD, en.anchor)
    Else
      ; a stampede with nothing chasing it
      s = AddSide(e, K_RADSTAG, ST_FLEE, EN_WALK, Flank(en, 100.0), 1500.0)
      SpawnGroup(e, s, Utility.RandomInt(3, 5), false)
    EndIf
    sides[e * SIDES_PER_ENC + s].combatant = false
  ElseIf t == T_WILDLIFE
    int r7 = Utility.RandomInt(0, 2)
    en.variant = r7
    If r7 == 0
      s = AddSide(e, K_RADSTAG, ST_FLEE, EN_WALK, Flank(en, 90.0), 1200.0)
      SpawnGroup(e, s, Utility.RandomInt(3, 4), false)
      s2 = AddSide(e, K_DOGS, ST_ATTACK, EN_WALK, Flank(en, 100.0), 2200.0)
      SpawnGroup(e, s2, Utility.RandomInt(3, 5), false)
      OrderSide(e, s2, ST_ATTACK, en.exitMarker)
    ElseIf r7 == 1
      s = AddSide(e, K_MOLERAT, ST_HOLD, EN_PRESENT, 0.0, 0.0)
      SpawnGroup(e, s, Utility.RandomInt(4, 6), false)
      s2 = AddSide(e, K_RADSCORPION, ST_ATTACK, EN_WALK, Flank(en, 120.0), 1500.0)
      SpawnGroup(e, s2, Utility.RandomInt(1, 2), false)
    Else
      s = AddSide(e, K_YAOGUAI, ST_HOLD, EN_PRESENT, 0.0, 0.0)
      SpawnGroup(e, s, 1, false)
      s2 = AddSide(e, K_DOGS, ST_ATTACK, EN_WALK, Flank(en, 90.0), 1600.0)
      SpawnGroup(e, s2, Utility.RandomInt(4, 5), false)
    EndIf
  ElseIf t == T_EXODUS
    s = AddSide(e, K_CIVILIAN, ST_FLEE, EN_WALK, Flank(en, 100.0), 1600.0)
    SpawnGroup(e, s, Utility.RandomInt(3, 4), false)
    sides[e * SIDES_PER_ENC + s].combatant = false
    s2 = AddSide(e, RandomHostileKit(-1, -1), ST_ATTACK, EN_WALK, Flank(en, 105.0), 2700.0)
    SpawnGroup(e, s2, Utility.RandomInt(3, 5), false)
    OrderSide(e, s2, ST_ATTACK, en.exitMarker)
    ; possible intervention in Beat()
  ElseIf t == T_INFILTRATION
    s = AddSide(e, K_CARAVAN, ST_HOLD, EN_PRESENT, 0.0, 0.0)
    SpawnGroup(e, s, Utility.RandomInt(4, 5), false)
    s2 = AddSide(e, K_RAIDER, ST_ATTACK, EN_WALK, Flank(en, Utility.RandomFloat(60.0, 120.0)), 2200.0)
    SpawnGroup(e, s2, Utility.RandomInt(3, 4), false)
    ; the reveal happens in Beat()
  EndIf
EndFunction

; =====================================================================================
; Scripted beats (per type). Everything else is the generic state machine.
; =====================================================================================
Function Beat(int e)
  Enc en = encs[e]
  int t = en.type
  int base = e * SIDES_PER_ENC
  If t == T_SKYFALL
    If en.step == 0 && en.pulses >= 7
      ; "Suddenly, Institute synths teleport into the surrounding area"
      en.step = 1
      Boom(en.anchor, F.ExplosionFlare, 300.0)
      SpawnGroup(e, 1, Utility.RandomInt(5, 7), false)
      en.phase = PH_FIGHT
      en.phasePulses = 0
      Log("Skyfall: Institute relay signatures - synths on the ground")
    ElseIf en.step == 1 && en.phasePulses >= 5
      en.step = 2
      If en.variant == 0
        OrderVertibirdsDeploy(e, 1)
      Else
        OrderSide(e, 0, ST_ATTACK, en.anchor)
      EndIf
    ElseIf en.step == 2 && en.phasePulses >= 16
      en.step = 3
      If en.variant == 0 && sides[base + 0].alive > 0 && sides[base + 1].alive >= 3
        OrderVertibirdsDeploy(e, 1)
      EndIf
    EndIf
  ElseIf t == T_APEX || t == T_ALLIES
    If en.step == 0 && en.pulses >= 10
      en.step = 1
      int apex = RandomApexKit()
      If t == T_ALLIES && PlayerRef.GetLevel() >= 25 && Utility.RandomInt(1, 100) <= 30
        apex = K_BEHEMOTH
      EndIf
      int s = AddSide(e, apex, ST_ATTACK, EN_WALK, Flank(en, -90.0), 1800.0)
      If s >= 0
        SpawnGroup(e, s, 1, false)
        Log(TypeName(t) + ": a " + KitName(apex) + " crashes the firefight")
        If t == T_ALLIES
          ; both gangs suddenly have a bigger problem
          Ceasefire(e, 0, 1, true)
        EndIf
      EndIf
    ElseIf t == T_ALLIES && en.step == 1 && sides[base + 2].alive <= 0 && sides[base + 2].spawned > 0
      en.step = 2
      Ceasefire(e, 0, 1, false)
      Log("Unlikely Allies: the shared threat is dead. Old grudges resume.")
    EndIf
  ElseIf t == T_RESCUE
    If en.step == 0 && en.pulses >= 4
      en.step = 1
      If F.BoSPrydwenArrived.GetValue() >= 1.0 && Utility.RandomInt(1, 100) <= 50
        SpawnVertibird(e, 1, Flank(en, 90.0), 2)
        en.variant = 1
      Else
        SpawnGroup(e, 1, Utility.RandomInt(3, 4), false)
      EndIf
      sides[base + 1].initial = sides[base + 1].alive
      Log("Search and Rescue: the rescue team is inbound")
    ElseIf en.step == 1 && en.variant == 1 && en.pulses >= 12
      en.step = 2
      OrderVertibirdsDeploy(e, 1)
    EndIf
  ElseIf t == T_SUPPLYDROP
    If en.step == 0 && en.pulses >= 6
      en.step = 1
      OrderVertibirdsDeploy(e, 1)
    ElseIf en.step == 1 && en.pulses >= 14
      en.step = 2
      AddProp(sides[base + 0].rally, F.CrateMilitary, 8.0, 0.0)
      AddProp(sides[base + 0].rally, F.CrateAmmo, 8.0, 0.0)
      Boom(sides[base + 0].rally, F.ExplosionFlare, 50.0)
      If en.nSides > 1
        SpawnGroup(e, 1, Utility.RandomInt(4, 6), false)
        Log("Supply Drop: somebody else saw the flare")
      EndIf
    EndIf
  ElseIf t == T_FALSEALARM
    If en.variant == 0 && en.pulses % 4 == 1 && en.pulses < 30
      Boom(en.anchor, F.ExplosionFrag, 500.0)
    ElseIf en.variant == 2 && en.pulses == 1
      Boom(en.anchor, F.ExplosionFlare, 50.0)
    EndIf
  ElseIf t == T_EXODUS
    If en.step == 0 && en.pulses >= 6
      en.step = 1
      If Utility.RandomInt(1, 100) <= 45
        int savior = K_MINUTEMEN
        If KitAvailable(K_BOS) && Utility.RandomInt(0, 1) == 1
          savior = K_BOS
        EndIf
        int s3 = AddSide(e, savior, ST_ATTACK, EN_WALK, Flank(en, -100.0), 2000.0)
        If s3 >= 0
          SpawnGroup(e, s3, Utility.RandomInt(3, 4), false)
          Log("Wasteland Exodus: " + KitName(savior) + " move to intervene")
        EndIf
      EndIf
    EndIf
  ElseIf t == T_INFILTRATION
    If en.step == 0 && en.phase == PH_FIGHT && en.phasePulses >= 6 && KitAvailable(K_INST)
      en.step = 1
      ; one of the travelers was never a traveler
      Unit mole = FirstLiving(e, 0, R_GRUNT)
      int s4 = AddSide(e, K_INST, ST_ATTACK, EN_TELEPORT, Flank(en, -90.0), 600.0)
      If s4 >= 0
        If mole != None
          mole.ref.AddSpell(F.TeleportOutSpell, False)
          Utility.Wait(1.5)
          ObjectReference spot = MakeMarker(mole.ref, 0.0, 0.0, false)
          RetireUnit(mole, true)
          Unit revealed = SpawnUnit(e, s4, F.SynthBoss, spot, 0.0, R_GRUNT, true)
          OrderUnit(revealed, ST_ATTACK, en.anchor)
          spot.Delete()
        EndIf
        SpawnGroup(e, s4, Utility.RandomInt(3, 4), false)
        Log("Synth Infiltration: the infiltrator is revealed and calls for extraction")
      EndIf
    EndIf
  ElseIf t == T_GHOSTPATROL
    If en.step == 0 && en.pulses >= 45
      en.step = 1
      en.phase = PH_WITHDRAW
      en.phasePulses = 0
      BeginWithdraw(e)
    EndIf
  EndIf
EndFunction

Unit Function FirstLiving(int e, int s, int role)
  int i = 0
  While i < units.Length
    Unit u = units[i]
    If u.enc == e && u.side == s && u.role == role && !u.dead
      Return u
    EndIf
    i += 1
  EndWhile
  Return None
EndFunction

Function Ceasefire(int e, int sA, int sB, bool on)
  ; Unlikely Allies: two sides share a faction for a while. Their side factions are removed
  ; while it lasts so the alliance is unambiguous, then restored.
  int i = 0
  While i < units.Length
    Unit u = units[i]
    If u.enc == e && !u.dead && (u.side == sA || u.side == sB)
      If on
        u.ref.RemoveFromFaction(SideFaction(u.side))
        u.ref.AddToFaction(F.CCE_CeasefireFaction)
      Else
        u.ref.RemoveFromFaction(F.CCE_CeasefireFaction)
        u.ref.AddToFaction(SideFaction(u.side))
      EndIf
      u.ref.StopCombat()
      u.ref.EvaluatePackage(False)
    EndIf
    i += 1
  EndWhile
  If on
    Log("Ceasefire declared between " + KitName(sides[e * SIDES_PER_ENC + sA].kit) + " and " + KitName(sides[e * SIDES_PER_ENC + sB].kit))
  EndIf
EndFunction

; =====================================================================================
; Pulse: the generic encounter state machine
; =====================================================================================
Function PulseAll()
  int e = 0
  While e < MAX_ENC
    If encs[e].type >= 0
      Pulse(e)
    EndIf
    e += 1
  EndWhile
EndFunction

Function Recount(int e)
  int base = e * SIDES_PER_ENC
  int s = 0
  While s < SIDES_PER_ENC
    sides[base + s].alive = 0
    s += 1
  EndWhile
  int i = 0
  While i < units.Length
    Unit u = units[i]
    If u.enc == e
      If !u.dead && (u.ref == None || u.ref.IsDead())
        u.dead = true
      EndIf
      If !u.dead && u.role != R_VERTIBIRD
        sides[base + u.side].alive += 1
      ElseIf !u.dead && u.role == R_VERTIBIRD
        ; an aircraft counts as presence but cannot hold ground on its own
        sides[base + u.side].alive += 1
      EndIf
    EndIf
    i += 1
  EndWhile
EndFunction

int Function CombatantSidesAlive(int e)
  int n = 0
  int s = 0
  While s < encs[e].nSides
    Side sd = sides[e * SIDES_PER_ENC + s]
    If sd.combatant && sd.alive > 0
      n += 1
    EndIf
    s += 1
  EndWhile
  Return n
EndFunction

bool Function AnyInCombat(int e)
  int i = 0
  While i < units.Length
    Unit u = units[i]
    If u.enc == e && !u.dead && u.ref.IsInCombat()
      Return true
    EndIf
    i += 1
  EndWhile
  Return false
EndFunction

Function Pulse(int e)
  Enc en = encs[e]
  en.pulses += 1
  en.phasePulses += 1
  Recount(e)

  ; riders that have been told to dismount become infantry
  int i = 0
  While i < units.Length
    Unit u = units[i]
    If u.enc == e && !u.dead
      If u.role == R_VERTIBIRD
        VertibirdPulse(e, u)
      ElseIf u.slot == SL_DISMOUNT
        u.ticks += 1
        If u.ticks >= 4
          u.vehicle = None
          If u.role == R_CREW
            OrderUnit(u, ST_HOLD, en.anchor)
          Else
            u.role = R_GRUNT
            OrderUnit(u, sides[e * SIDES_PER_ENC + u.side].stance, en.anchor)
          EndIf
        EndIf
      EndIf
    EndIf
    i += 1
  EndWhile

  ; the player walked away: resolve it quietly instead of simulating an empty battlefield
  float d = en.anchor.GetDistance(PlayerRef)
  If d > 14000.0 || PlayerRef.IsInInterior() && en.pulses > 30
    OffscreenResolve(e)
    Return
  EndIf

  If en.phase == PH_BUILDUP
    Beat(e)
    If en.phase == PH_BUILDUP && (AnyInCombat(e) || en.phasePulses >= 40)
      en.phase = PH_FIGHT
      en.phasePulses = 0
      Log("enc " + e + " -> FIGHT at pulse " + en.pulses)
    EndIf
  ElseIf en.phase == PH_FIGHT
    Beat(e)
    If en.phase != PH_FIGHT
      Return
    EndIf
    If en.phasePulses % 5 == 0
      Escalate(e)
      LogState(e)
    EndIf
    int alive = CombatantSidesAlive(e)
    bool pendingSides = PendingArrivals(e)
    If alive <= 1 && !pendingSides
      en.quiet += 1
    Else
      en.quiet = 0
    EndIf
    ; resolved once the survivors have had the field to themselves for a few pulses
    ; (they may still be "in combat" with the player or the local wildlife - that is not our fight)
    If en.quiet >= 3 || (en.quiet >= 1 && !AnyInCombat(e))
      en.phase = PH_AFTERMATH
      en.phasePulses = 0
      BeginAftermath(e)
    ElseIf en.phasePulses >= 150
      Log("enc " + e + " stalemate - both sides break contact")
      en.phase = PH_WITHDRAW
      en.phasePulses = 0
      BeginWithdraw(e)
    EndIf
  ElseIf en.phase == PH_AFTERMATH
    If en.phasePulses >= 18
      en.phase = PH_WITHDRAW
      en.phasePulses = 0
      BeginWithdraw(e)
    EndIf
  ElseIf en.phase == PH_WITHDRAW
    If en.phasePulses >= 12
      EndEncounter(e)
    EndIf
  EndIf
EndFunction

bool Function PendingArrivals(int e)
  ; scripted sides that have not shown up yet keep the encounter open
  Enc en = encs[e]
  If en.type == T_SKYFALL && en.step == 0
    Return true
  ElseIf (en.type == T_APEX || en.type == T_ALLIES) && en.step == 0
    Return true
  ElseIf en.type == T_RESCUE && en.step == 0
    Return true
  ElseIf en.type == T_SUPPLYDROP && en.step < 2
    Return true
  ElseIf en.type == T_ALLIES && en.step == 1
    Return true
  ElseIf (en.type == T_GHOSTPATROL || en.type == T_FALSEALARM) && en.pulses < 45
    Return true
  ElseIf (en.type == T_NIGHT || en.type == T_CONVOY || en.type == T_HIGHWAY || en.type == T_EXODUS || en.type == T_CLEANUP || en.type == T_WILDLIFE) && en.pulses < 30
    Return true
  EndIf
  Return false
EndFunction

Function Escalate(int e)
  ; reinforcement and complication rolls. Outcomes come from the actual fight, these only
  ; decide whether more bodies show up, and never beyond the population budget.
  Enc en = encs[e]
  int base = e * SIDES_PER_ENC
  If en.waves < en.maxWaves && Budget() >= 3
    int s = 0
    While s < en.nSides
      Side sd = sides[base + s]
      If sd.combatant && sd.initial > 0 && sd.alive > 0 && sd.alive * 2 <= sd.initial
        int chance = 30
        If sd.kit == K_FERAL
          chance = 55
        ElseIf sd.kit == K_INST
          chance = 45
        ElseIf sd.kit == K_BOS
          chance = 35
        ElseIf sd.kit >= K_DEATHCLAW
          chance = 0
        EndIf
        If Utility.RandomInt(1, 100) <= chance
          en.waves += 1
          int n = Utility.RandomInt(2, 4)
          If sd.kit == K_BOS && F.BoSPrydwenArrived.GetValue() >= 1.0 && Budget() >= 5 && Utility.RandomInt(1, 100) <= 60
            Unit bird = SpawnVertibird(e, s, sd.angle + 40.0, 2)
            If bird != None
              bird.mode = 1
              SetSlot(bird, SL_LAND)
              Log("Reinforcement wave " + en.waves + ": Brotherhood vertibird inbound")
            EndIf
          Else
            SpawnGroup(e, s, n, true)
            Log("Reinforcement wave " + en.waves + " for " + KitName(sd.kit))
          EndIf
          s = en.nSides   ; one wave per roll
        EndIf
      EndIf
      s += 1
    EndWhile
  EndIf
  ; rare complication: somebody uninvited
  If !en.complicated && en.phasePulses >= 10 && en.nSides < SIDES_PER_ENC && Budget() >= 3 && en.type != T_APEX && en.type != T_ALLIES && en.type != T_FALSEALARM
    int odds = 6
    If en.tier == 2
      odds = 14
    ElseIf en.tier == 1
      odds = 9
    EndIf
    If Utility.RandomInt(1, 100) <= odds
      en.complicated = true
      int kit
      int count = 1
      If Utility.RandomInt(1, 100) <= 50 && PlayerRef.GetLevel() >= 8
        kit = RandomApexKit()
      Else
        kit = RandomHostileKit(sides[base].kit, sides[base + 1].kit)
        count = Utility.RandomInt(3, 4)
      EndIf
      int s2 = AddSide(e, kit, ST_ATTACK, EN_WALK, en.heading + Utility.RandomFloat(0.0, 360.0), 2600.0)
      If s2 >= 0
        SpawnGroup(e, s2, count, false)
        Log("COMPLICATION: " + KitName(kit) + " drawn in by the noise")
      EndIf
    EndIf
  EndIf
EndFunction

Function LogState(int e)
  Enc en = encs[e]
  string line = "enc " + e + " [" + TypeName(en.type) + "] phase=" + en.phase + " pulse=" + en.pulses + " waves=" + en.waves + " |"
  int s = 0
  While s < en.nSides
    Side sd = sides[e * SIDES_PER_ENC + s]
    line += " " + KitName(sd.kit) + " " + sd.alive + "/" + sd.spawned
    If sd.truce && !sd.provoked
      line += "(truce)"
    EndIf
    s += 1
  EndWhile
  Log(line + " | live=" + LiveCount() + " tracked=" + units.Length)
EndFunction

; =====================================================================================
; Resolution, aftermath, withdrawal
; =====================================================================================
int Function WinnerSide(int e)
  int best = -1
  int bestAlive = 0
  int s = 0
  While s < encs[e].nSides
    Side sd = sides[e * SIDES_PER_ENC + s]
    If sd.combatant && sd.alive > bestAlive
      best = s
      bestAlive = sd.alive
    EndIf
    s += 1
  EndWhile
  Return best
EndFunction

Function Remember(int e, int winner)
  Enc en = encs[e]
  Memory m = new Memory
  m.x = en.anchor.GetPositionX()
  m.y = en.anchor.GetPositionY()
  m.z = en.anchor.GetPositionZ()
  m.type = en.type
  m.when = Utility.GetCurrentGameTime()
  If winner >= 0
    m.winnerKit = sides[e * SIDES_PER_ENC + winner].kit
  EndIf
  int s = 0
  While s < en.nSides
    If s != winner && sides[e * SIDES_PER_ENC + s].combatant
      m.loserKit = sides[e * SIDES_PER_ENC + s].kit
    EndIf
    s += 1
  EndWhile
  memories.Add(m, 1)
  If memories.Length > 8
    memories.Remove(0, 1)
  EndIf
EndFunction

Function BeginAftermath(int e)
  Enc en = encs[e]
  int w = WinnerSide(e)
  string outcome = "nobody left standing"
  If w >= 0
    Side sd = sides[e * SIDES_PER_ENC + w]
    outcome = KitName(sd.kit) + " hold the field with " + sd.alive + " of " + sd.spawned
    ; survivors secure the area and pick over what is left
    OrderSide(e, w, ST_HOLD, en.anchor)
  EndIf
  Log("=== RESOLVED enc " + e + " [" + TypeName(en.type) + "] after " + en.pulses + " pulses: " + outcome)
  Remember(e, w)
  totalResolved += 1
  ; something worth walking over for
  If en.tier >= 1 && Utility.RandomInt(1, 100) <= 60
    AddProp(en.anchor, F.CrateAmmo, 6.0, 0.0)
  EndIf
EndFunction

Function BeginWithdraw(int e)
  ; everyone still alive leaves the way their faction would
  Enc en = encs[e]
  int i = 0
  While i < units.Length
    Unit u = units[i]
    If u.enc == e && !u.dead
      Side sd = sides[e * SIDES_PER_ENC + u.side]
      If u.role == R_VERTIBIRD
        If u.mode != 3
          u.mode = 4
          u.ref.SetLinkedRef(en.exitMarker, F.RELinkOrbit)
          SetSlot(u, SL_ORBIT)
        EndIf
      ElseIf u.slot == SL_RIDE
        ; stays aboard
      ElseIf sd.kit == K_INST
        u.ref.AddSpell(F.TeleportOutSpell, False)
        u.mode = 9   ; relayed out, removed at EndEncounter
      Else
        OrderUnit(u, ST_PASS, en.exitMarker)
      EndIf
    EndIf
    i += 1
  EndWhile
  Log("enc " + e + " survivors withdrawing")
EndFunction

Function EndEncounter(int e)
  Enc en = encs[e]
  If en.type < 0
    Return
  EndIf
  int i = units.Length - 1
  While i >= 0
    Unit u = units[i]
    If u.enc == e
      If !u.dead && u.mode == 9 && u.role != R_VERTIBIRD
        RetireUnit(u, true)
      Else
        ReleaseUnit(u)
      EndIf
    EndIf
    i -= 1
  EndWhile
  int s = 0
  While s < SIDES_PER_ENC
    Side sd = sides[e * SIDES_PER_ENC + s]
    If sd.rally != None
      sd.rally.Delete()
      sd.rally = None
    EndIf
    sd.kit = -1
    s += 1
  EndWhile
  ; the anchor and exit are kept alive by the orphans' linked refs until the janitor is done with them
  AddExistingProp(en.anchor, 1.0)
  AddExistingProp(en.exitMarker, 1.0)
  en.anchor = None
  en.exitMarker = None
  Log("=== END enc " + e + " [" + TypeName(en.type) + "]")
  If TierOf(en.type) == 2
    lastMajorEnd = Utility.GetCurrentGameTime()
  EndIf
  en.type = -1
  lastEncounterEnd = Utility.GetCurrentGameTime()
  lastX = PlayerRef.GetPositionX()
  lastY = PlayerRef.GetPositionY()
EndFunction

Function AddExistingProp(ObjectReference r, float hoursToLive)
  If r == None
    Return
  EndIf
  Prop pr = new Prop
  pr.ref = r
  pr.expires = Utility.GetCurrentGameTime() + hoursToLive / 24.0
  props.Add(pr, 1)
EndFunction

Function ReleaseUnit(Unit u)
  ; the encounter is over for this actor: it becomes an orphan the janitor removes once unseen
  u.enc = -1
  u.ticks = 0
  If u.ref != None
    UnregisterForRemoteEvent(u.ref, "OnDeath")
    UnregisterForHitEvent(u.ref, PlayerRef, None, None, -1, -1, -1, -1, True)
  EndIf
EndFunction

Function RetireUnit(Unit u, bool now)
  ; remove an actor from the world immediately (relayed out, replaced, purged)
  If u.ref != None
    RefCollectionAlias a = SlotAlias(u.slot)
    If a != None
      a.RemoveRef(u.ref)
    EndIf
    UnregisterForRemoteEvent(u.ref, "OnDeath")
    UnregisterForHitEvent(u.ref, PlayerRef, None, None, -1, -1, -1, -1, True)
    u.ref.Disable(False)
    u.ref.Delete()
  EndIf
  u.ref = None
  u.dead = true
  u.enc = -1
  u.slot = SL_NONE
EndFunction

Function OffscreenResolve(int e)
  ; The player left. Decide the outcome by weight of numbers, remember it, remove everything.
  Enc en = encs[e]
  Recount(e)
  int total = 0
  int s = 0
  While s < en.nSides
    If sides[e * SIDES_PER_ENC + s].combatant
      total += sides[e * SIDES_PER_ENC + s].alive
    EndIf
    s += 1
  EndWhile
  int w = -1
  If total > 0
    int roll = Utility.RandomInt(1, total)
    s = 0
    While s < en.nSides && w < 0
      If sides[e * SIDES_PER_ENC + s].combatant
        roll -= sides[e * SIDES_PER_ENC + s].alive
        If roll <= 0
          w = s
        EndIf
      EndIf
      s += 1
    EndWhile
  EndIf
  string who = "nobody"
  If w >= 0
    who = KitName(sides[e * SIDES_PER_ENC + w].kit)
  EndIf
  Log("=== OFFSCREEN enc " + e + " [" + TypeName(en.type) + "]: resolved without a witness, " + who + " prevailed")
  Remember(e, w)
  totalResolved += 1
  int i = units.Length - 1
  While i >= 0
    If units[i].enc == e
      RetireUnit(units[i], true)
    EndIf
    i -= 1
  EndWhile
  EndEncounter(e)
EndFunction

; =====================================================================================
; Janitor: nothing the engine spawns is allowed to accumulate
; =====================================================================================
Function Janitor()
  If units == None
    Return
  EndIf
  int corpses = 0
  int i = units.Length - 1
  While i >= 0
    Unit u = units[i]
    If u.ref == None
      units.Remove(i, 1)
    ElseIf u.enc < 0
      u.ticks += 1
      bool isDead = u.dead || u.ref.IsDead()
      bool unseen = !u.ref.Is3DLoaded() || u.ref.GetDistance(PlayerRef) > 9000.0
      ; living orphans leave once out of sight; bodies may linger for looting, but not forever
      If unseen || (!isDead && u.ticks > 45) && !PlayerRef.HasDetectionLOS(u.ref) || isDead && u.ticks > 180
        RetireUnit(u, true)
        units.Remove(i, 1)
      ElseIf isDead
        corpses += 1
      EndIf
    EndIf
    i -= 1
  EndWhile
  ; corpse cap: trim oldest first
  int cap = F.CCE_MaxCorpses.GetValue() as int
  i = 0
  While corpses > cap && i < units.Length
    Unit c = units[i]
    If c.enc < 0 && c.ref != None && c.ref.IsDead()
      RetireUnit(c, true)
      corpses -= 1
    EndIf
    i += 1
  EndWhile
  ; props and markers
  float now = Utility.GetCurrentGameTime()
  i = props.Length - 1
  While i >= 0
    Prop p = props[i]
    If p.ref == None
      props.Remove(i, 1)
    ElseIf now >= p.expires && (!p.ref.Is3DLoaded() || p.ref.GetDistance(PlayerRef) > 6000.0)
      p.ref.Disable(False)
      p.ref.Delete()
      props.Remove(i, 1)
    EndIf
    i -= 1
  EndWhile
EndFunction

; =====================================================================================
; Events: deaths and provocation
; =====================================================================================
Event Actor.OnDeath(Actor akSender, Actor akKiller)
  int i = units.FindStruct("ref", akSender)
  If i < 0
    Return
  EndIf
  Unit u = units[i]
  u.dead = true
  RefCollectionAlias a = SlotAlias(u.slot)
  If a != None
    a.RemoveRef(akSender)
  EndIf
  u.slot = SL_NONE
  If u.enc >= 0
    Side sd = sides[u.enc * SIDES_PER_ENC + u.side]
    string killer = "the world"
    If akKiller == PlayerRef
      killer = "the player"
    ElseIf akKiller != None
      int k = units.FindStruct("ref", akKiller)
      If k >= 0 && units[k].enc >= 0
        killer = KitName(sides[units[k].enc * SIDES_PER_ENC + units[k].side].kit)
      Else
        killer = "an outsider"
      EndIf
    EndIf
    Log("DEATH enc " + u.enc + ": " + KitName(sd.kit) + " (role " + u.role + ") killed by " + killer)
    If akKiller == PlayerRef
      sd.killedByPlayer += 1
      If sd.truce && !sd.provoked
        Provoke(u.enc, u.side)
      EndIf
    EndIf
    If u.role == R_VERTIBIRD
      Log("VERTIBIRD DOWN (enc " + u.enc + ")")
      If encs[u.enc].anchor != None
        AddProp(akSender, F.SmokeLarge, 2.0, 0.0)
      EndIf
    EndIf
  EndIf
EndEvent

Event OnHit(ObjectReference akTarget, ObjectReference akAggressor, Form akSource, Projectile akProjectile, bool abPowerAttack, bool abSneakAttack, bool abBashAttack, bool abHitBlocked, string asMaterialName)
  Actor victim = akTarget as Actor
  If victim == None || akAggressor != PlayerRef
    Return
  EndIf
  int i = units.FindStruct("ref", victim)
  If i < 0
    Return
  EndIf
  Unit u = units[i]
  If u.enc < 0
    Return
  EndIf
  Side sd = sides[u.enc * SIDES_PER_ENC + u.side]
  If !sd.truce || sd.provoked
    Return
  EndIf
  sd.warnings += 1
  If sd.warnings >= 2
    Provoke(u.enc, u.side)
  Else
    ; one stray round is forgiven, once
    If sd.kit == K_INST
      Notice("Synth unit: \"Hostile action logged. Cease fire or be designated a target.\"")
    Else
      Notice("\"Watch your fire! We're not your enemy!\"")
    EndIf
    RegisterForHitEvent(victim, PlayerRef, None, None, -1, -1, -1, -1, True)
  EndIf
EndEvent

Function Provoke(int e, int s)
  ; Encounter-scoped hostility: only this side of this encounter turns on the player.
  ; No vanilla faction relation or reputation is touched.
  Side sd = sides[e * SIDES_PER_ENC + s]
  If sd.provoked
    Return
  EndIf
  sd.provoked = true
  int i = 0
  While i < units.Length
    Unit u = units[i]
    If u.enc == e && u.side == s && !u.dead
      u.ref.RemoveFromFaction(F.CCE_TruceFaction)
      If u.role != R_CIVILIAN
        u.ref.StartCombat(PlayerRef, False)
      EndIf
    EndIf
    i += 1
  EndWhile
  If sd.kit == K_INST
    Notice("Synth unit: \"Target designated. Engaging.\"")
  EndIf
  Log("PROVOKED: " + KitName(sd.kit) + " of enc " + e + " now hostile to the player (this encounter only)")
EndFunction

; =====================================================================================
; Developer sandbox - callable from the console:
;   cqf CCE_Director Trigger 0          start encounter type 0 (see docs/ENCOUNTERS.md)
;   cqf CCE_Director Custom 2 4 5 6     kit 2 vs kit 4, 5 and 6 fighters
;   cqf CCE_Director Reinforce 0        add a wave to side 0 of the active encounter
;   cqf CCE_Director TestVertibirds 2   vertibird flight + deployment test
;   cqf CCE_Director TestTeleport 5     relay-in test
;   cqf CCE_Director Status             state dump (also written to the log)
;   cqf CCE_Director EndAll             ask every encounter to withdraw
;   cqf CCE_Director Purge              delete everything the engine ever spawned, now
;   cqf CCE_Director Menu               open the Field Controller menu
; =====================================================================================
Function Trigger(int type)
  If type < 0 || type >= ENC_TYPES
    Debug.Notification("[CCE] Unknown encounter type " + type)
    Return
  EndIf
  If StartEncounter(type, true)
    Debug.Notification("[CCE] " + TypeName(type) + " is underway.")
  Else
    Debug.Notification("[CCE] Could not start " + TypeName(type) + " here (see log).")
  EndIf
EndFunction

Function Custom(int kitA, int kitB, int countA, int countB)
  int e = FreeSlot()
  If e < 0
    Debug.Notification("[CCE] No free encounter slot.")
    Return
  EndIf
  ObjectReference anchor = FindAnchor(2600.0, 4000.0, true)
  If anchor == None
    Debug.Notification("[CCE] No valid spot near you.")
    Return
  EndIf
  Enc en = encs[e]
  en.type = T_TERRITORIAL
  en.phase = PH_BUILDUP
  en.pulses = 0
  en.phasePulses = 0
  en.step = 0
  en.nSides = 0
  en.waves = 0
  en.maxWaves = 1
  en.tier = 0
  en.variant = 99
  en.complicated = true
  en.forced = true
  en.quiet = 0
  en.anchor = anchor
  en.heading = HeadingTo(PlayerRef, anchor)
  en.exitMarker = MakeMarker(anchor, en.heading, 5500.0, true)
  int s = AddSide(e, kitA, ST_HOLD, EN_PRESENT, 0.0, 0.0)
  SpawnGroup(e, s, countA, false)
  int entry = EN_WALK
  If kitB == K_INST
    entry = EN_TELEPORT
  EndIf
  int s2 = AddSide(e, kitB, ST_ATTACK, entry, Flank(en, 90.0), 2000.0)
  SpawnGroup(e, s2, countB, false)
  totalStarted += 1
  Log("=== START enc " + e + ": CUSTOM " + KitName(kitA) + " x" + countA + " vs " + KitName(kitB) + " x" + countB)
  StartTimer(PULSE_INTERVAL, TIMER_PULSE)
  Debug.Notification("[CCE] Custom battle: " + KitName(kitA) + " vs " + KitName(kitB))
EndFunction

Function Reinforce(int side)
  int e = 0
  While e < MAX_ENC
    If encs[e].type >= 0 && side < encs[e].nSides
      int made = SpawnGroup(e, side, 3, true)
      Debug.Notification("[CCE] Reinforced " + KitName(sides[e * SIDES_PER_ENC + side].kit) + " with " + made)
      Return
    EndIf
    e += 1
  EndWhile
  Debug.Notification("[CCE] No active encounter to reinforce.")
EndFunction

Function TestVertibirds(int count)
  int e = FreeSlot()
  ObjectReference anchor = FindAnchor(2500.0, 3500.0, true)
  If e < 0 || anchor == None
    Debug.Notification("[CCE] Vertibird test could not start.")
    Return
  EndIf
  Enc en = encs[e]
  en.type = T_SUPPLYDROP
  en.phase = PH_BUILDUP
  en.pulses = 0
  en.phasePulses = 0
  en.step = 0
  en.nSides = 0
  en.waves = 0
  en.maxWaves = 0
  en.tier = 1
  en.variant = 99
  en.complicated = true
  en.forced = true
  en.quiet = 0
  en.anchor = anchor
  en.heading = HeadingTo(PlayerRef, anchor)
  en.exitMarker = MakeMarker(anchor, en.heading, 5500.0, true)
  int s = AddSide(e, K_BOS, ST_HOLD, EN_WALK, Flank(en, 90.0), 400.0)
  int i = 0
  While i < count
    SpawnVertibird(e, s, Flank(en, 60.0 + 60.0 * i), 2)
    i += 1
  EndWhile
  sides[e * SIDES_PER_ENC + s].initial = sides[e * SIDES_PER_ENC + s].alive
  totalStarted += 1
  Log("=== START enc " + e + ": VERTIBIRD TEST x" + count)
  StartTimer(PULSE_INTERVAL, TIMER_PULSE)
  Debug.Notification("[CCE] Vertibird test: " + count + " aircraft inbound.")
EndFunction

Function TestTeleport(int count)
  int e = FreeSlot()
  ObjectReference anchor = FindAnchor(900.0, 1500.0, true)
  If e < 0 || anchor == None
    Debug.Notification("[CCE] Teleport test could not start.")
    Return
  EndIf
  Enc en = encs[e]
  en.type = T_GHOSTPATROL
  en.phase = PH_BUILDUP
  en.pulses = 0
  en.phasePulses = 0
  en.step = 0
  en.nSides = 0
  en.waves = 0
  en.maxWaves = 0
  en.tier = 0
  en.variant = 99
  en.complicated = true
  en.forced = true
  en.quiet = 0
  en.anchor = anchor
  en.heading = HeadingTo(PlayerRef, anchor)
  en.exitMarker = MakeMarker(anchor, en.heading, 4000.0, true)
  int s = AddSide(e, K_INST, ST_HOLD, EN_TELEPORT, 0.0, 0.0)
  SpawnGroup(e, s, count, false)
  totalStarted += 1
  Log("=== START enc " + e + ": TELEPORT TEST x" + count)
  StartTimer(PULSE_INTERVAL, TIMER_PULSE)
EndFunction

string Function StatusText()
  string t = "Chaos Engine v" + VERSION + "\n"
  t += "Enabled: " + (F.CCE_Enabled.GetValue() as int) + "   Frequency: " + (F.CCE_Frequency.GetValue() as int) + "\n"
  t += "Started: " + totalStarted + "   Resolved: " + totalResolved + "\n"
  t += "Live actors: " + LiveCount() + " / " + (F.CCE_MaxActors.GetValue() as int) + "   Tracked: " + units.Length + "   Props: " + props.Length + "\n"
  float hours = (Utility.GetCurrentGameTime() - lastEncounterEnd) * 24.0
  t += "Hours since last: " + hours + " (cooldown " + CooldownHours(F.CCE_Frequency.GetValue() as int) + ")\n"
  t += "Player eligible: " + PlayerEligible(false) + "   Battle sites remembered: " + memories.Length + "\n"
  int e = 0
  While e < MAX_ENC
    Enc en = encs[e]
    If en.type >= 0
      t += "\n[" + e + "] " + TypeName(en.type) + " phase " + en.phase + " pulse " + en.pulses + "\n"
      int s = 0
      While s < en.nSides
        Side sd = sides[e * SIDES_PER_ENC + s]
        t += "   " + KitName(sd.kit) + ": " + sd.alive + "/" + sd.spawned
        If sd.truce && !sd.provoked
          t += " (truce)"
        ElseIf sd.provoked
          t += " (PROVOKED)"
        EndIf
        t += "\n"
        s += 1
      EndWhile
    EndIf
    e += 1
  EndWhile
  Return t
EndFunction

Function Status()
  string t = StatusText()
  Log("STATUS\n" + t)
  Debug.MessageBox(t)
EndFunction

Function EndAll()
  int e = 0
  While e < MAX_ENC
    If encs[e].type >= 0 && encs[e].phase != PH_WITHDRAW
      encs[e].phase = PH_WITHDRAW
      encs[e].phasePulses = 0
      BeginWithdraw(e)
    EndIf
    e += 1
  EndWhile
  Debug.Notification("[CCE] All encounters ordered to withdraw.")
EndFunction

Function Purge()
  ; the big red button: every actor, marker and prop the engine created is deleted right now
  int e = 0
  While e < MAX_ENC
    If encs[e].type >= 0
      int i = units.Length - 1
      While i >= 0
        If units[i].enc == e
          RetireUnit(units[i], true)
        EndIf
        i -= 1
      EndWhile
      EndEncounter(e)
    EndIf
    e += 1
  EndWhile
  int j = units.Length - 1
  While j >= 0
    RetireUnit(units[j], true)
    j -= 1
  EndWhile
  units.Clear()
  j = props.Length - 1
  While j >= 0
    If props[j].ref != None
      props[j].ref.Disable(False)
      props[j].ref.Delete()
    EndIf
    j -= 1
  EndWhile
  props.Clear()
  F.Travelers.RemoveAll()
  F.Walkers.RemoveAll()
  F.Holders.RemoveAll()
  F.Followers.RemoveAll()
  F.VBOrbit.RemoveAll()
  F.VBLand.RemoveAll()
  F.VBHover.RemoveAll()
  F.Riders.RemoveAll()
  F.Dismount.RemoveAll()
  busy = false
  Log("PURGE complete. tracked=" + units.Length + " props=" + props.Length)
  Debug.Notification("[CCE] Purged. Nothing of ours is left in the world.")
EndFunction

; ----- Field Controller (in-game menu, no F4SE / MCM required) ---------------------------
Event Actor.OnItemEquipped(Actor akSender, Form akBaseObject, ObjectReference akReference)
  If akBaseObject == F.CCE_FieldController
    PlayerRef.AddItem(F.CCE_FieldController, 1, True)
    Utility.Wait(0.3)
    Menu()
  EndIf
EndEvent

Function GiveController()
  If PlayerRef.GetItemCount(F.CCE_FieldController) < 1
    PlayerRef.AddItem(F.CCE_FieldController, 1, False)
  EndIf
EndFunction

Function Menu()
  bool open = true
  While open
    int b = F.CCE_MenuMain.Show(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
    If b == 0
      MenuEncounters()
      open = false
    ElseIf b == 1
      Status()
      open = false
    ElseIf b == 2
      int fq = F.CCE_MenuFreq.Show(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
      If fq >= 0 && fq <= 4
        F.CCE_Frequency.SetValue(fq as float)
        Log("Frequency preset set to " + fq)
      EndIf
    ElseIf b == 3
      Reinforce(Utility.RandomInt(0, 1))
      open = false
    ElseIf b == 4
      EndAll()
      open = false
    ElseIf b == 5
      Purge()
      open = false
    ElseIf b == 6
      F.CCE_DebugNotify.SetValue(1.0 - F.CCE_DebugNotify.GetValue())
    ElseIf b == 7
      F.CCE_IgnoreStoryGate.SetValue(1.0 - F.CCE_IgnoreStoryGate.GetValue())
      Debug.Notification("[CCE] Story gate ignored: " + (F.CCE_IgnoreStoryGate.GetValue() as int))
    ElseIf b == 8
      F.CCE_AutoTest.SetValue(1.0)
      Debug.Notification("[CCE] Self test armed. Watch the log.")
      open = false
    Else
      open = false
    EndIf
  EndWhile
EndFunction

Function MenuEncounters()
  int page = 0
  While page >= 0
    Message m = F.CCE_MenuEnc1
    If page == 1
      m = F.CCE_MenuEnc2
    ElseIf page == 2
      m = F.CCE_MenuEnc3
    EndIf
    int b = m.Show(0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0)
    If b >= 0 && b <= 6
      Trigger(page * 7 + b)
      page = -1
    ElseIf b == 7
      page = (page + 1) % 3
    Else
      page = -1
    EndIf
  EndWhile
EndFunction

; =====================================================================================
; Scripted self test (set CCE_AutoTest to 1). Writes "TEST" lines to the CCE user log so a
; run can be verified from outside the game.
; =====================================================================================
Function AutoTestTick()
  autoTestTicks += 1
  If autoTestStep == 0
    Log("TEST begin. interior=" + PlayerRef.IsInInterior() + " level=" + PlayerRef.GetLevel() + " pos=" + PlayerRef.GetPositionX() + "," + PlayerRef.GetPositionY() + "," + PlayerRef.GetPositionZ())
    Log("TEST forms: XMarker=" + F.XMarker + " Vertibird=" + F.Vertibird + " Synth=" + F.Synth + " TeleportIn=" + F.TeleportInSpell + " Travelers=" + F.Travelers + " Truce=" + F.CCE_TruceFaction)
    F.CCE_IgnoreStoryGate.SetValue(1.0)
    Debug.SetGodMode(True)   ; the test character must outlive the test
    GiveController()
    ObjectReference probe = FindAnchor(3000.0, 4600.0, true)
    If probe != None
      Log("TEST anchor OK at distance " + probe.GetDistance(PlayerRef) + " loaded3D=" + probe.Is3DLoaded() + " cellAttached=" + probe.GetParentCell().IsAttached())
      probe.Delete()
    Else
      Log("TEST anchor FAILED")
    EndIf
    autoTestStep = 1
    autoTestTicks = 0
  ElseIf autoTestStep == 1
    Log("TEST step 1: custom battle Raiders vs Gunners")
    Custom(K_RAIDER, K_GUNNER, 4, 4)
    autoTestStep = 2
    autoTestTicks = 0
  ElseIf autoTestStep == 2
    If CountActive() == 0 || autoTestTicks > 30
      Log("TEST step 1 finished. active=" + CountActive() + " ticks=" + autoTestTicks + " resolved=" + totalResolved)
      If CountActive() > 0
        Purge()
      EndIf
      autoTestStep = 3
      autoTestTicks = 0
    EndIf
  ElseIf autoTestStep == 3
    Log("TEST step 2: Operation Skyfall")
    StartEncounter(T_SKYFALL, true)
    autoTestStep = 4
    autoTestTicks = 0
  ElseIf autoTestStep == 4
    If CountActive() == 0 || autoTestTicks > 45
      Log("TEST step 2 finished. active=" + CountActive() + " ticks=" + autoTestTicks + " resolved=" + totalResolved)
      Purge()
      autoTestStep = 5
      autoTestTicks = 0
    EndIf
  ElseIf autoTestStep == 5
    Janitor()
    Log("TEST complete. tracked=" + units.Length + " props=" + props.Length + " started=" + totalStarted + " resolved=" + totalResolved)
    F.CCE_AutoTest.SetValue(0.0)
    autoTestStep = 0
  EndIf
EndFunction
