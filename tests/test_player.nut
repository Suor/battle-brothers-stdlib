local Player = ::std.Player;
local rng = ::std.rng

local player = {
    m = {
        Level = 1
        LevelUps = 1
        Attributes = []
        Talents = [0 2 0 2 0 3 0 0]
        Skills = {
            Skills = []
            function hasSkill(id) {return false}
            function add(item) {
                this.Skills.push(item)
            }
            function getAllSkillsOfType(type) {return this.Skills}
        }
    }
    function getName() {
        return "Hackflow"
    }
    function getSkills() {return this.m.Skills}
    function fillAttributeLevelUpValues(_amount, _maxOnly = false, _minOnly = false) {
        if (this.m.Attributes.len() == 0)
        {
            this.m.Attributes.resize(this.Const.Attributes.COUNT);

            for( local i = 0; i != this.Const.Attributes.COUNT; i = ++i )
            {
                this.m.Attributes[i] = [];
            }
        }

        for( local i = 0; i != this.Const.Attributes.COUNT; i = ++i )
        {
            for( local j = 0; j < _amount; j = ++j )
            {
                if (_minOnly)
                {
                    this.m.Attributes[i].insert(0, 1);
                }
                else if (_maxOnly)
                {
                    this.m.Attributes[i].insert(0, 3);
                }
                else
                {
                    this.m.Attributes[i].insert(0, 2);
                }
            }
        }
    }
    function getBackground() {
        return {
            function getNameOnly() {
                return "Hackflow"
            }
            function onChangeAttributes() {
                return {
                    Hitpoints = [-7, -7]
                    Bravery = [-7, -7]
                    Stamina = [0, 0]
                    Initiative = [15, 20]
                    MeleeSkill = [15, 18]
                    RangedSkill = [10, 10]
                    MeleeDefense = [0, 3]
                    RangedDefense = [10, 10]
                }
            }
            function getExcludedTalents() {
                return [
                    ::Const.Attributes.Initiative,
                    ::Const.Attributes.RangedSkill,
                    ::Const.Attributes.RangedDefense
                ]
            }
            function isUntalented() {return false}
            function isExcluded(_id) {return false}
        }
    }
}


// Talents
rng.reset(9);
Player.addTalents(player, 1);
assertEq(player.m.Talents, [0 2 0 2 0 3 1 0])

rng.reset(9);
Player.rerollTalents(player, 6, {excluded = "strict"});
assertEq(player.m.Talents, [2 2 1 0 1 0 3 0])

rng.reset(9);
Player.rerollTalents(player, 6, {excluded = "relaxed"});
assertEq(player.m.Talents, [1 1 2 0 1 0 2 1])

rng.reset(9);
Player.rerollTalents(player, 6, {excluded = "ignored"});
assertEq(player.m.Talents, [0 0 1 1 2 1 2 1])

rng.reset(9);
Player.rerollTalents(player, 6, {weighted = true, excluded = "strict"});
assertEq(player.m.Talents, [2 1 2 0 1 0 3 0])

rng.reset(9);
Player.rerollTalents(player, 6, {weighted = true, excluded = "relaxed"});
assertEq(player.m.Talents, [1 2 1 0 1 0 3 1])

rng.reset(9);
Player.rerollTalents(player, 6, {weighted = true, excluded = "ignored"});
assertEq(player.m.Talents, [0 0 1 1 1 1 2 3])
print("Player: talents OK\n");


// Traits
local function assertSkillsNum(num) {
    assertEq(player.getSkills().Skills.len(), num);
    player.getSkills().Skills = [];
}

Player.addTraits(player, 0)
assertSkillsNum(0)

rng.reset(6);
Player.addTraits(player, 1)
assertSkillsNum(1)

rng.reset(77);
Player.addTraits(player, 3)
assertSkillsNum(3)

// Stupid mode
rng.reset(71);
Player.addTraits(player, 1, {bad = false, stupid = true})
assertSkillsNum(2) // a so-so one and a good one to make up for it
// No good traits
rng.reset(77);
Player.addTraits(player, 3, {good = false})
local traitIds = {};
foreach (t in ::Const.CharacterTraits) traitIds[t[1]] <- t[0];
assertEq(player.getSkills().Skills.map(@(s) Player.traitType(traitIds[s.Script])).filter(@(_, t) t == "GOOD"), [])
assertSkillsNum(3)
local function typesWith(_mod) {
    ::Hooks <- {hasMod = @(_id) _id == _mod};
    local types = ["trait.deathwish" "trait.impatient"].map(@(id) Player.traitType(id));
    delete ::Hooks;
    return types;
}
assertEq(["trait.deathwish" "trait.impatient"].map(@(id) Player.traitType(id)), ["GOOD" "GOOD"]);
assertEq(typesWith("mod_reforged"), ["GOOD" "GOOD"]);
assertEq(typesWith("mod_legends"), ["SOSO" "SOSO"]);
assertEq(typesWith("mod_hardened"), ["GOOD" "SOSO"]);

// What is so-so with a mod isn't given without so-so ones
local origTraits = ::Const.CharacterTraits;
::Const.CharacterTraits = [["trait.deathwish" "deathwish"], ["trait.impatient" "impatient"]];
::Hooks <- {hasMod = @(_id) _id == "mod_legends"};
Player.addTraits(player, 2, {soso = false});
assertSkillsNum(0);
delete ::Hooks;
::Const.CharacterTraits = origTraits;

assertEq(Player.traitType("trait.addict"), "BAD");
assertEq(Player.traitType("trait.old"), "SOSO");
assertEq(Player.traitType("trait.ph_fear_nobles"), "BAD");
assertEq(Player.traitType("trait.ph_hate_nobles"), "GOOD");
foreach (id in ["legend_heavy", "legend_lumbering"])
    assertEq(Player.traitType("trait." + id), "SOSO");
assertEq(Player.traitType("trait.legend_sureshot"), "GOOD");
print("Player: traits OK\n");

// Background excludes are respected: only the non-excluded trait can be added
local origGetBackground = player.getBackground;
player.getBackground = function () {
    return {
        function isExcluded(_id) {return _id != "trait.short_sighted"}
    }
}
rng.reset(6);
Player.addTraits(player, 1)
assertEq(player.getSkills().Skills[0].Script, "scripts/skills/traits/short_sighted_trait");
assertSkillsNum(1)
player.getBackground = origGetBackground;

// Present trait excludes are respected: everything is blocked, nothing added
player.getSkills().Skills.push({ function isExcluded(_id) {return true} })
Player.addTraits(player, 2)
assertSkillsNum(1)

// ... unless opted out
player.getSkills().Skills.push({ function isExcluded(_id) {return true} })
rng.reset(6);
Player.addTraits(player, 2, {excludes = false})
assertSkillsNum(3)

// Skills without isExcluded() must not crash the check: SkillType.Passive includes the Trait
// bit, so passive skills built straight from skill are caught by the Trait filter too.
player.getSkills().Skills.push({})
rng.reset(6);
Player.addTraits(player, 1)
assertSkillsNum(2)
print("Player: trait excludes OK\n");
