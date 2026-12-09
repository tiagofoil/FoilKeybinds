-- Recommended macros for the Macros tab. Shape: docs/superpowers/specs/2026-12-09-macros-tab-design.md "Data";
-- checked by tests/run.lua ("macro data: shape and spell IDs").
-- Sources (WoW Forever guides on mobalytics.gg, read 2026-12-08; notes in wow-keybinds/research_notes,
-- mobalytics_macros_A.md, mobalytics_macros_B.md, forever_macros_C.md): Hunter by Feor and Gladius Gaming,
-- Rogue by Djexde and DonTheCrown, Warrior by Ahlaundoh and KallTorak, Feral Druid (bear tank) by Visp,
-- Arcane Mage by Wrdlbrmpft, Shaman by NickTew, Priest by DoubleZug, Feyo, Twicks and Toleduck,
-- Warlock (Demonology, Destruction) by Crix. The "why" texts are ours, not the guides' words.
-- Ready (slot): the column model builds it. Copy only (text): {id} is the client's spell name, {id:rank} adds
-- the client's rank text. Spell IDs: the class guide files first, else the trainer fixture; racials and pet
-- abilities from wowhead.com/forever and wowhead.com/classic (allow list RACIAL_PET in tests/run.lua).
--
-- Dropped, and why:
-- Hunter, Scatter Shot with /stopattack (Feor): talent not in the Hunter guide file, its Forever ID unchecked.
-- Hunter, "Summon Hawk version" of Arcane Shot + Claw (Gladius Gaming): the page shows the same text as the
--   Arcane Shot one, a duplicate.
-- Hunter, /petattack, /petfollow, /petmoveto (Gladius Gaming): no spell; the Keys tab pet command slots do this.
-- Rogue, main hand and off hand Instant Poison (Djexde): English item names, and does nothing as written.
-- Warrior, Shield Bash / Pummel (Ahlaundoh): [equipped:Shield] needs the client's own item type name.
-- Druid, Feral Charge (Cat) + Prowl (Visp): the guide says the mechanic was hotfixed out; Forever ID unchecked.
-- Shaman, /startattack (Tiqqle): no spell; the Start attack key flag does it.
-- Shaman, Totemic Projection at the cursor (NickTew): spell not in the guide file or the trainer data, ID unchecked.
-- Priest, castsequence wand (Feyo): same purpose as the wand macro below (DoubleZug, Twicks, Toleduck).
-- Priest, Binding Heal with Flash Heal on yourself (Feyo): spell not in the guide file or trainer data, ID unchecked.
-- Priest, use and equip Skull of Impending Doom (Feyo): English item name.
-- Priest, weapon swap to a Spirit weapon (Feyo): placeholder English item names.
-- Priest, /use 8 (Feyo): a gear slot, nothing class specific.
-- Priest, /focus (Toleduck): no spell; the game's Focus Target key binding does it.
-- Priest, the Flee and Slow Fall lines of the cancel aura macro (Feyo): an item effect and a Mage spell; the
--   Levitate line is kept.
-- Merged: Eagle Eye (Feor, Gladius Gaming); Riposte / Sinister Strike (Djexde, DonTheCrown); wand
-- (DoubleZug "/!shoot", Twicks, Toleduck); self Dispel Magic (Feyo, Toleduck); Earth Shock with /stopcasting
-- (NickTew, two macros); Searing Pain with /petattack (Crix, Demonology and Destruction guides).
FoilKeybindsMacros = FoilKeybindsMacros or {}

local function L(en, ptBR) return { en = en, ptBR = ptBR } end
local function S(id, name) return { spellID = id, name = name } end
local function R(id, name) return { spellID = id, name = name, racial = true } end

FoilKeybindsMacros.HUNTER = {
  {
    name = L("Mend or revive pet", "Curar ou reviver o ajudante"),
    why = L("One key for the pet: it heals the pet while it lives and brings it back once it dies.",
      "Uma tecla só para o ajudante: cura enquanto ele está vivo e traz de volta quando morre."),
    source = "Mobalytics, Feor",
    text = "/cast [target=pet,dead] {982}; [target=pet,exists] {136}; {982}",
    names = { [982] = "Revive Pet", [136] = "Mend Pet" },
  },
  {
    name = L("Feign Death, stop casting", "Fingir de Morto parando o cast"),
    why = L("Cuts your cast short so Feign Death goes out at once when a fight turns bad.",
      "Corta o que você está lançando para a magia sair na hora quando a luta aperta."),
    source = "Mobalytics, Feor",
    slot = { spellID = 5384, name = "Feign Death", stopCast = true },
  },
  {
    name = L("Drop Aspect of the Cheetah", "Tirar o Aspecto do Guepardo"),
    why = L("Takes the speed aspect off with no global cooldown, so you can fight the moment you stop running.",
      "Tira o aspecto de velocidade sem tempo de recarga global, para lutar assim que parar de correr."),
    source = "Mobalytics, Feor",
    text = "/cancelaura {5118}",
    names = { [5118] = "Aspect of the Cheetah" },
  },
  {
    name = L("Eagle Eye hop", "Olho de Águia em saltos"),
    why = L("Press it again while looking through Eagle Eye to move the view further instead of ending it. Good for finding rares.",
      "Apertar de novo durante a visão leva o olhar mais longe em vez de encerrar. Bom para achar raros."),
    source = "Mobalytics, Feor and Gladius Gaming",
    slot = { spellID = 6197, name = "Eagle Eye", keepOn = true },
  },
  {
    name = L("Flare without losing the circle", "Sinalizador sem perder o círculo"),
    why = L("You can press it again and again without the targeting circle going away.",
      "Dá para apertar várias vezes sem o círculo de mira sumir."),
    source = "Mobalytics, Feor",
    slot = { spellID = 1543, name = "Flare", keepOn = true },
  },
  {
    name = L("Rapid Fire with your racial", "Tiro Rápido com o racial"),
    why = L("Uses your damage racial on the same press as Rapid Fire. Only the racial your character has is kept.",
      "Usa o seu racial de dano no mesmo aperto do cooldown. Fica só o racial que o seu personagem tem."),
    source = "Mobalytics, Feor",
    slot = { spellID = 3045, name = "Rapid Fire",
      with = { R(20572, "Blood Fury"), R(1259799, "Elune's Light"), R(20554, "Berserking") } },
  },
  {
    name = L("Arcane Shot and pet Claw", "Tiro Arcano e Garra do ajudante"),
    why = L("Fires Arcane Shot and has the pet use Claw on the same press, so its focus never sits full.",
      "Lança o tiro e manda o ajudante usar Garra no mesmo aperto, para o foco dele nunca ficar cheio parado."),
    source = "Mobalytics, Gladius Gaming",
    text = "#showtooltip {3044}\n/cast {3044}\n/cast {16827}",
    names = { [3044] = "Arcane Shot", [16827] = "Claw" },
  },
  {
    name = L("Mark on mouseover, pet back", "Marca no mouseover, ajudante de volta"),
    why = L("Marks the enemy under the mouse (or your target) and calls the pet back on passive, ready for a clean pull.",
      "Marca o inimigo sob o mouse (ou o alvo) e chama o ajudante de volta no passivo, pronto para um pull limpo."),
    source = "Mobalytics, Gladius Gaming",
    text = "#showtooltip {1130}\n/petpassive\n/petfollow\n/cast [@mouseover, harm][] {1130}",
    names = { [1130] = "Hunter's Mark" },
  },
  {
    name = L("Pet taunt on demand", "Provocar com o ajudante"),
    why = L("Puts the pet's taunt on a key of yours, so you choose when it pulls the enemy off you.",
      "Coloca a provocação do ajudante numa tecla sua, para você escolher quando ele tira o inimigo de você."),
    source = "Mobalytics, Gladius Gaming",
    text = "#showtooltip {2649}\n/cast {2649}",
    names = { [2649] = "Growl" },
  },
  {
    name = L("Freezing Trap, pet passive", "Armadilha Congelante, ajudante passivo"),
    why = L("Calls the pet back and drops the trap, so the enemy chasing it runs into the trap. Set the pet to defensive again after.",
      "Recolhe o ajudante e solta a armadilha: o inimigo que corre atrás dele cai nela. Depois volte o ajudante para defensivo."),
    source = "Mobalytics, Gladius Gaming",
    text = "#showtooltip {1499}\n/petpassive\n/cast {1499}",
    names = { [1499] = "Freezing Trap" },
  },
  {
    name = L("Beast attack speed", "Velocidade de ataque da fera"),
    why = L("Prints your target's attack speed in chat, to judge a beast before you tame it.",
      "Mostra no chat a velocidade de ataque do alvo, para avaliar uma fera antes de domar."),
    source = "Mobalytics, Gladius Gaming",
    text = '/run mainSpeed, offSpeed = UnitAttackSpeed("target") print(format("%s: attack speed = %.2f", GetUnitName("target"), mainSpeed))',
  },
}

FoilKeybindsMacros.ROGUE = {
  {
    name = L("Riposte or Sinister Strike", "Ripostar ou Golpe Sinistro"),
    why = L("Uses Riposte whenever it lights up and Sinister Strike the rest of the time, and turns auto attack on even with no energy.",
      "Usa Ripostar quando acende e o golpe principal no resto do tempo, e liga o ataque automático mesmo sem energia."),
    source = "Mobalytics, Djexde and DonTheCrown",
    spec = 11573,
    slot = { spellID = 1752, name = "Sinister Strike", with = { S(14251, "Riposte") } },
    key = { startAttack = true },
  },
  {
    name = L("Stealth that stays on", "Furtividade que não cancela"),
    why = L("Safe to spam: when you are already in stealth it does nothing instead of taking you out.",
      "Pode apertar à vontade: se você já está furtivo, não faz nada em vez de tirar você da furtividade."),
    source = "Mobalytics, Djexde",
    slot = { spellID = 1784, name = "Stealth", keepOn = true },
  },
  {
    name = L("All cooldowns at once", "Todas as recargas juntas"),
    why = L("Fires Adrenaline Rush, Blade Flurry and both trinket slots together for a burst.",
      "Solta as duas recargas de Combate e os dois berloques de uma vez, para um pico de dano."),
    source = "Mobalytics, Djexde",
    text = "#showtooltip\n/cast {13750}\n/cast {13877}\n/use 13\n/use 14",
    names = { [13750] = "Adrenaline Rush", [13877] = "Blade Flurry" },
  },
  {
    name = L("Pick Pocket + Cheap Shot", "Bater Carteira + Golpe Baixo"),
    why = L("Picks the enemy's pocket and opens with Cheap Shot on the same press, for extra loot every fight. A failed pick pocket breaks stealth.",
      "Bate a carteira e abre com o atordoamento no mesmo aperto, ganhando saque extra a cada luta. Se o furto falhar, você sai da furtividade."),
    source = "Mobalytics, DonTheCrown",
    slot = { spellID = 1833, name = "Cheap Shot", with = { S(921, "Pick Pocket") } },
  },
  {
    name = L("Pick Pocket + Garrote", "Bater Carteira + Garrote"),
    why = L("The same free loot before the fight, opening with Garrote.",
      "O mesmo saque grátis antes da luta, abrindo com o Garrote."),
    source = "Mobalytics, DonTheCrown",
    slot = { spellID = 703, name = "Garrote", with = { S(921, "Pick Pocket") } },
  },
  {
    name = L("Pick Pocket + Ambush", "Bater Carteira + Emboscar"),
    why = L("The same free loot before the fight, opening with Ambush.",
      "O mesmo saque grátis antes da luta, abrindo com Emboscar."),
    source = "Mobalytics, DonTheCrown",
    slot = { spellID = 8676, name = "Ambush", with = { S(921, "Pick Pocket") } },
  },
  {
    name = L("Sap the nearest player", "Aturdir o jogador mais próximo"),
    why = L("Targets the nearest enemy player and tries Sap and Pick Pocket on them. Spam it to find a rogue hiding in stealth.",
      "Mira o jogador inimigo mais próximo e tenta Aturdir e Bater Carteira nele. Aperte várias vezes para achar um ladino escondido."),
    source = "Mobalytics, DonTheCrown",
    text = "#showtooltip {6770}\n/cleartarget\n/targetenemyplayer\n/cast [harm, nodead] {6770}\n/cast {921}\n/stopattack",
    names = { [6770] = "Sap", [921] = "Pick Pocket" },
  },
}

FoilKeybindsMacros.WARRIOR = {
  {
    name = L("Berserker Rage with stance", "Raiva Incontrolada com postura"),
    why = L("Goes into Berserker Stance when you are not in it, and uses Berserker Rage once you are.",
      "Entra na Postura de Berserker se você não estiver nela e usa a Raiva Incontrolada quando já estiver."),
    source = "Mobalytics, Ahlaundoh",
    text = "#showtooltip {18499}\n/cast [stance:1/2] {2458}; {18499}",
    names = { [18499] = "Berserker Rage", [2458] = "Berserker Stance" },
  },
  {
    name = L("Shield Block + Revenge", "Levantar Escudo + Revanche"),
    why = L("Raises Shield Block and uses Revenge on one press, with auto attack kept on. Fewer keys while leveling a tank.",
      "Ergue o bloqueio e usa a Revanche num aperto só, mantendo o ataque automático. Menos teclas para subir de nível como tanque."),
    source = "Mobalytics, Ahlaundoh",
    slot = { spellID = 6572, name = "Revenge", with = { S(2565, "Shield Block") } },
    key = { startAttack = true },
  },
  {
    name = L("Overpower from any stance", "Subjugar de qualquer postura"),
    why = L("Switches to Battle Stance and uses Overpower from the same key, no stance key first.",
      "Troca para a Postura de Batalha e usa a habilidade na mesma tecla, sem tecla de postura antes."),
    source = "Mobalytics, KallTorak",
    slot = { spellID = 7384, name = "Overpower", with = { S(2457, "Battle Stance") } },
  },
  {
    name = L("Retaliation from any stance", "Retaliação de qualquer postura"),
    why = L("Switches to Battle Stance and uses Retaliation from the same key.",
      "Troca para a Postura de Batalha e usa a Retaliação na mesma tecla."),
    source = "Mobalytics, KallTorak",
    slot = { spellID = 20230, name = "Retaliation", with = { S(2457, "Battle Stance") } },
  },
  {
    name = L("Recklessness from any stance", "Temeridade de qualquer postura"),
    why = L("Switches to Berserker Stance and uses Recklessness from the same key.",
      "Troca para a Postura de Berserker e usa a recarga na mesma tecla."),
    source = "Mobalytics, KallTorak",
    slot = { spellID = 1719, name = "Recklessness", with = { S(2458, "Berserker Stance") } },
  },
  {
    name = L("Disarm from any stance", "Desarmar de qualquer postura"),
    why = L("Switches to Defensive Stance and uses Disarm from the same key.",
      "Troca para a Postura de Defesa e desarma na mesma tecla."),
    source = "Mobalytics, KallTorak",
    slot = { spellID = 676, name = "Disarm", with = { S(71, "Defensive Stance") } },
  },
  {
    name = L("Mocking Blow from any stance", "Golpe Zombeteiro de qualquer postura"),
    why = L("Switches to Battle Stance and uses Mocking Blow from the same key.",
      "Troca para a Postura de Batalha e usa a provocação na mesma tecla."),
    source = "Mobalytics, KallTorak",
    slot = { spellID = 694, name = "Mocking Blow", with = { S(2457, "Battle Stance") } },
  },
  {
    name = L("Shield Block from any stance", "Levantar Escudo de qualquer postura"),
    why = L("Switches to Defensive Stance and raises Shield Block from the same key.",
      "Troca para a Postura de Defesa e ergue o bloqueio na mesma tecla."),
    source = "Mobalytics, KallTorak",
    slot = { spellID = 2565, name = "Shield Block", with = { S(71, "Defensive Stance") } },
  },
}

FoilKeybindsMacros.DRUID = {
  {
    name = L("Powershift Cat Form", "Powershift na Forma de Felino"),
    why = L("Shifts into Cat Form even when you are already in it, which breaks roots and slows.",
      "Entra na Forma de Felino mesmo já estando nela, o que tira enraizamentos e lentidões."),
    source = "Mobalytics, Visp",
    spec = 11347,
    slot = { spellID = 768, name = "Cat Form", keepOn = true },
  },
  {
    name = L("Faerie Fire on mouseover", "Fogo Feérico no mouseover"),
    why = L("Casts on the enemy under the mouse first, your target otherwise.",
      "Lança no inimigo sob o mouse primeiro e, sem ele, no seu alvo."),
    source = "Mobalytics, Visp",
    slot = { spellID = 770, name = "Faerie Fire" },
  },
  {
    name = L("Rejuvenation on mouseover", "Rejuvenescer no mouseover"),
    why = L("Heals the friend under the mouse first, your target otherwise.",
      "Cura o aliado sob o mouse primeiro e, sem ele, o seu alvo."),
    source = "Mobalytics, Visp",
    slot = { spellID = 774, name = "Rejuvenation" },
  },
  {
    name = L("Hurricane at the cursor", "Furacão no cursor"),
    why = L("Drops Hurricane where the mouse points, with no targeting circle to click.",
      "Solta a magia em área onde o mouse aponta, sem precisar clicar no círculo de mira."),
    source = "Mobalytics, Visp",
    text = "#showtooltip\n/cast [@cursor] {16914}",
    names = { [16914] = "Hurricane" },
  },
}

FoilKeybindsMacros.MAGE = {
  {
    name = L("Find and tag a mob", "Achar e marcar um monstro"),
    why = L("Targets a mob by name and hits it with Fire Blast, to see if a rare is up and tag it first. Write the mob's name over \"Name of the mob\".",
      "Mira um monstro pelo nome e acerta com uma magia instantânea, para ver se um raro nasceu e marcar ele primeiro. Troque \"Name of the mob\" pelo nome do monstro."),
    source = "Mobalytics, Wrdlbrmpft",
    text = "/tar Name of the mob\n/cast {2136}",
    names = { [2136] = "Fire Blast" },
  },
  {
    name = L("Arcane Missiles without clipping", "Mísseis Arcanos sem cortar"),
    why = L("Pressing it again during the channel does nothing, so you never cut your own missiles short.",
      "Apertar de novo durante a canalização não faz nada, então você nunca corta os próprios mísseis."),
    source = "Mobalytics, Wrdlbrmpft",
    slot = { spellID = 5143, name = "Arcane Missiles", noclip = true },
  },
  {
    name = L("Frostbolt that waits for channels", "Seta de Gelo que espera a canalização"),
    why = L("Frostbolt that will not break a channel you have running, like Arcane Missiles or Evocation.",
      "A magia não interrompe uma canalização em andamento, como os mísseis ou a Evocação."),
    source = "Mobalytics, Wrdlbrmpft",
    text = "/cast [nochanneling] {116}",
    names = { [116] = "Frostbolt" },
  },
  {
    name = L("Presence of Mind + Arcane Wrath", "Presença de Espírito + Ira Arcana"),
    why = L("Uses Presence of Mind whenever it is ready, so the Arcane Wrath on the same press goes out instant.",
      "Usa o talento de conjuração instantânea sempre que estiver pronto, e a magia do mesmo aperto sai na hora."),
    source = "Mobalytics, Wrdlbrmpft",
    spec = 11582,
    slot = { spellID = 1326079, name = "Arcane Wrath", with = { S(12043, "Presence of Mind") } },
  },
  {
    name = L("Arcane Power + Arcane Wrath", "Poder Arcano + Ira Arcana"),
    why = L("Uses Arcane Power each time it comes off cooldown while you cast Arcane Wrath.",
      "Ativa o Poder Arcano sempre que a recarga volta, enquanto você lança a magia principal."),
    source = "Mobalytics, Wrdlbrmpft",
    spec = 11582,
    slot = { spellID = 1326079, name = "Arcane Wrath", with = { S(12042, "Arcane Power") } },
  },
}

FoilKeybindsMacros.SHAMAN = {
  {
    name = L("Earth Shock interrupt", "Choque Terreno para interromper"),
    why = L("Stops your own cast and shocks at once, on the enemy under the mouse or your target. Made for interrupts.",
      "Para o que você está lançando e dá o choque na hora, no inimigo sob o mouse ou no alvo. Feito para interromper."),
    source = "Mobalytics, NickTew",
    slot = { spellID = 8042, name = "Earth Shock", stopCast = true },
  },
  {
    name = L("Earth Shock rank 1 interrupt", "Choque Terreno grau 1 para interromper"),
    why = L("The same interrupt at rank 1, for a fraction of the mana when stopping the cast is all you need.",
      "A mesma interrupção no grau 1, gastando bem menos mana quando você só quer cortar a magia."),
    source = "Mobalytics, NickTew",
    slot = { spellID = 8042, name = "Earth Shock", stopCast = true, rank = true },
  },
  {
    name = L("Flame Shock on mouseover", "Choque Flamejante no mouseover"),
    why = L("Spread the burn over several enemies by pointing at each one, no target change.",
      "Espalha a queimadura por vários inimigos só apontando o mouse, sem trocar de alvo."),
    source = "Mobalytics, NickTew",
    slot = { spellID = 8050, name = "Flame Shock" },
  },
  {
    name = L("Frost Shock on mouseover", "Choque Gélido no mouseover"),
    why = L("Slows the enemy under the mouse while you kite, no target change.",
      "Deixa lento o inimigo sob o mouse enquanto você foge (kite), sem trocar de alvo."),
    source = "Mobalytics, NickTew",
    slot = { spellID = 8056, name = "Frost Shock" },
  },
  {
    name = L("Lesser Healing Wave on mouseover", "Onda Curativa Menor no mouseover"),
    why = L("A quick heal on the friend under the mouse, your target otherwise.",
      "Cura rápida no aliado sob o mouse ou, sem ele, no alvo."),
    source = "Mobalytics, NickTew",
    slot = { spellID = 8004, name = "Lesser Healing Wave" },
  },
  {
    name = L("Healing Wave on mouseover", "Onda Curativa no mouseover"),
    why = L("The bigger heal that is easier on mana, on the friend under the mouse or your target.",
      "A cura maior e mais econômica, no aliado sob o mouse ou no alvo."),
    source = "Mobalytics, NickTew",
    slot = { spellID = 331, name = "Healing Wave" },
  },
}

FoilKeybindsMacros.PRIEST = {
  {
    name = L("Wand that stays on", "Varinha que não desliga"),
    why = L("Starts the wand and keeps it shooting if you press the key again by mistake.",
      "Liga a varinha e mantém ela atirando se você apertar a tecla de novo sem querer."),
    source = "Mobalytics, DoubleZug, Twicks and Toleduck",
    slot = { spellID = 5019, name = "Shoot", keepOn = true },
  },
  {
    name = L("Tag a respawning mob", "Marcar monstro que renasce"),
    why = L("Grabs the nearest enemy and puts Shadow Word: Pain on it. Spam it to tag a mob the moment it respawns.",
      "Pega o inimigo mais próximo e aplica Palavra Sombria: Dor nele. Aperte várias vezes para marcar um monstro assim que ele renasce."),
    source = "Mobalytics, DoubleZug",
    text = "/cleartarget\n/targetenemy [noharm][dead]\n/startattack\n/cast {589}",
    names = { [589] = "Shadow Word: Pain" },
  },
  {
    name = L("Mind Vision that stays on", "Visão da Mente que não cancela"),
    why = L("Pressing it again keeps the vision going instead of ending it.",
      "Apertar de novo mantém a visão em vez de encerrar."),
    source = "Mobalytics, Feyo",
    slot = { spellID = 2096, name = "Mind Vision", keepOn = true },
  },
  {
    name = L("Renew on mouseover", "Renovar no mouseover"),
    why = L("Renews the friend under the mouse, your friendly target otherwise. Works the same for any helpful spell.",
      "Aplica a cura no aliado sob o mouse ou no alvo amigo. Serve igual para qualquer magia de ajuda."),
    source = "Mobalytics, Feyo",
    slot = { spellID = 139, name = "Renew" },
  },
  {
    name = L("Renew rank 1 on mouseover", "Renovar grau 1 no mouseover"),
    why = L("A cheap rank 1 Renew to top people up, worth it until about level 30 to 40.",
      "Renovar no grau 1, barato para completar a vida, vale até perto do nível 30 a 40."),
    source = "Mobalytics, Toleduck",
    slot = { spellID = 139, name = "Renew", rank = true },
  },
  {
    name = L("Power Word: Shield on mouseover", "Palavra de Poder: Escudo no mouseover"),
    why = L("Shields the friend under the mouse, your target otherwise.",
      "Põe o escudo no aliado sob o mouse ou no alvo."),
    source = "Mobalytics, Twicks",
    slot = { spellID = 17, name = "Power Word: Shield" },
  },
  {
    name = L("Dispel yourself", "Dissipar em você"),
    why = L("Removes magic from you without losing your target.",
      "Tira efeitos mágicos de você sem perder o alvo."),
    source = "Mobalytics, Feyo and Toleduck",
    text = "#showtooltip\n/cast [@player] {527}",
    names = { [527] = "Dispel Magic" },
  },
  {
    name = L("Dispel on mouseover", "Dissipar no mouseover"),
    why = L("Dispels the friend under the mouse, or you when there is nobody there.",
      "Dissipa o aliado sob o mouse ou você mesmo quando não há ninguém."),
    source = "Mobalytics, Toleduck",
    text = "#showtooltip\n/cast [@mouseover,exists][@player] {527}",
    names = { [527] = "Dispel Magic" },
  },
  {
    name = L("Cure Disease on mouseover", "Curar Doença no mouseover"),
    why = L("Cures the friend under the mouse, or you when there is nobody there.",
      "Cura a doença do aliado sob o mouse ou a sua quando não há ninguém."),
    source = "Mobalytics, Toleduck",
    text = "#showtooltip\n/cast [@mouseover,exists][@player] {528}",
    names = { [528] = "Cure Disease" },
  },
  {
    name = L("Abolish Disease on mouseover", "Abolir Doença no mouseover"),
    why = L("The same mouseover cure with Abolish Disease, once you have trained it.",
      "A mesma cura no mouseover, com a versão que vai limpando aos poucos, depois de aprender."),
    source = "Mobalytics, Toleduck",
    text = "#showtooltip\n/cast [@mouseover,exists][@player] {552}",
    names = { [552] = "Abolish Disease" },
  },
  {
    name = L("Shield your enemy's target", "Escudo no alvo do inimigo"),
    why = L("Shields whoever your enemy target is hitting, handy when the tank dies and the mob picks someone new.",
      "Põe o escudo em quem o seu alvo inimigo está atacando, útil quando o tanque morre e o monstro escolhe outra vítima."),
    source = "Mobalytics, Feyo",
    text = "#showtooltip {17}\n/cast [@targettarget] {17}",
    names = { [17] = "Power Word: Shield" },
  },
  {
    name = L("Dispel your focus", "Dissipar o foco"),
    why = L("Dispels your focus without changing your target.",
      "Dissipa o seu foco sem trocar de alvo."),
    source = "Mobalytics, Feyo",
    text = "#showtooltip\n/cast [target=focus] {527}",
    names = { [527] = "Dispel Magic" },
  },
  {
    name = L("Silence your focus", "Silenciar o foco"),
    why = L("Silences the caster you set as focus while you keep hitting your own target.",
      "Silencia o conjurador marcado como foco enquanto você segue batendo no seu alvo."),
    source = "Mobalytics, Toleduck",
    text = "#showtooltip\n/cast [target=focus] {15487}",
    names = { [15487] = "Silence" },
  },
  {
    name = L("Cancel Levitate", "Cancelar Levitar"),
    why = L("Takes Levitate off with a key instead of clicking the buff away.",
      "Tira a levitação por uma tecla em vez de clicar no buff."),
    source = "Mobalytics, Feyo",
    text = "#showtooltip\n/cancelaura {1706}",
    names = { [1706] = "Levitate" },
  },
  {
    name = L("Psychic Scream, rank 1 on Ctrl", "Grito Psíquico, grau 1 no Ctrl"),
    why = L("Hold Ctrl for a cheap rank 1 fear when mana is low; without Ctrl you get the top rank.",
      "Com Ctrl, o grau 1 para assustar gastando pouca mana; sem Ctrl, o grau mais alto."),
    source = "Mobalytics, Feyo",
    text = "#showtooltip\n/cast [mod: ctrl] {8122:rank}; {8122}",
    names = { [8122] = "Psychic Scream" },
  },
  {
    name = L("Mind Control, Shackle on Alt", "Controle Mental, Agrilhoar no Alt"),
    why = L("Mind Control on the key and Shackle Undead with Alt held: two crowd controls in one slot.",
      "Controle Mental na tecla e, com Alt, a magia que prende mortos-vivos: dois controles no mesmo lugar."),
    source = "Mobalytics, Feyo",
    text = "#showtooltip\n/cast [mod: alt] {9484}; {605}",
    names = { [9484] = "Shackle Undead", [605] = "Mind Control" },
  },
  {
    name = L("Mind Flay without clipping", "Açoite Mental sem cortar"),
    why = L("Spam it without cutting the channel short, so the last tick always lands.",
      "Pode apertar à vontade sem cortar a canalização, então o último tique sempre acerta."),
    source = "Mobalytics, Twicks",
    spec = 11622,
    slot = { spellID = 15407, name = "Mind Flay", noclip = true },
  },
  {
    name = L("Mind Blast after Mind Flay", "Impacto Mental depois do Açoite"),
    why = L("Mind Blast that waits for Mind Flay to finish instead of cutting it.",
      "O Impacto Mental espera a canalização terminar em vez de cortar ela."),
    source = "Mobalytics, Twicks",
    spec = 11622,
    text = "#showtooltip\n/use [nochanneling:{15407}]{8092}",
    names = { [15407] = "Mind Flay", [8092] = "Mind Blast" },
  },
}

FoilKeybindsMacros.WARLOCK = {
  {
    name = L("Searing Pain with pet attack", "Dor Lancinante com ataque do demônio"),
    why = L("Sends your demon at the target each time you cast Searing Pain, so it always hits the branded enemy.",
      "Manda o demônio atacar o alvo a cada lançamento da magia, para ele sempre bater no inimigo marcado."),
    source = "Mobalytics, Crix",
    slot = { spellID = 5676, name = "Searing Pain" },
    key = { petAttack = true },
  },
}
