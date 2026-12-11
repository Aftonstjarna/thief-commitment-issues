// Commitment Issues mod (commitment_issues.kpf)
// Intercepts quick_save and quick_load actions via qs_hook and blocks them when:
// 1. Optional Iron Man mode (ci_ironman_mode):
//    - 1 (Mission): saving allowed only at mission start (and between missions via debrief);
//      quickload blocked; death/failure restarts the mission.
//    - 2 (Campaign): saving and quickload blocked everywhere; death/failure restarts campaign.
// 2. Player HP < 50% of the current difficulty's MAX_HP (quick_load remains allowed when HP <= 0 / dead unless Iron Man)
// 3. Any active hostile AI is actively fighting (AIAttack / AITarget on Player, or AI_Mode == Combat)
//    or actively searching with weapon raised (AIInvest link with AI.GetAlertLevel >= 2).

if ("g_QSRestrictOverlay" in getroottable() && g_QSRestrictOverlay != null) {
	try {
		DarkOverlay.RemoveHandler(g_QSRestrictOverlay);
	} catch (e) {
	}
	g_QSRestrictOverlay = null;
}

g_QSRestrictState <- {
	initialized = false,
	lastPlayer = 0,
	lastSimTime = -1,
	missionStartCanSave = false,
	loggedWindowClosed = false,
	pubModActive = -1,
	pubCanSave = -1,
	pubDiff = -1,
	pubStartMiss = -1
};

class QSRestrictOverlay extends IDarkOverlayHandler {
	function ArmHook() {
		Debug.Command("set", "qs_hook set qs_attempt_");
	}

	function GetConfigInt(name, defaultVal) {
		if (Engine.ConfigIsDefined(name)) {
			local v = int_ref();
			Engine.ConfigGetInt(name, v);
			return v.tointeger();
		}
		return defaultVal;
	}

	function GetIronManMode() {
		local mode = GetConfigInt("ci_ironman_mode", 0);
		if (mode < 0) {
			return 0;
		}
		if (mode > 2) {
			return 2;
		}
		return mode;
	}

	function PublishIntFlag(stateKey, cfgName, value) {
		if (g_QSRestrictState[stateKey] != value) {
			g_QSRestrictState[stateKey] = value;
			Debug.Command("set", cfgName + " " + value);
		}
	}

	function IsBaseCampaign() {
		try {
			local fm = string();
			Version.GetCurrentFM(fm);
			return fm.tostring() == "";
		} catch (e) {
			return false;
		}
	}

	function ResolveCampaignStartMission() {
		if (IsBaseCampaign()) {
			if (Quest.Exists("CIIronManStartMiss")) {
				local saved = Quest.Get("CIIronManStartMiss");
				if (saved > 0) {
					return saved;
				}
			}
			local cur = DarkGame.GetCurrentMission();
			local startMiss = (cur == 1) ? 1 : 2;
			Quest.Set("CIIronManStartMiss", startMiss, eQuestDataType.kQuestDataCampaign);
			return startMiss;
		}

		local visited = {};
		local m = 1;
		for (local step = 0; step < 64; step++) {
			if (m <= 0 || (m in visited)) {
				break;
			}
			visited[m] <- true;

			local flags = Data.GetString("missflag", "miss_" + m, "", "strings").tolower();
			local isSkip = (flags.find("skip") != null);
			if (!isSkip) {
				local titleStr = Data.GetString("titles", "title_" + m, "", "strings");
				local shortStr = Data.GetString("titles", "short_" + m, "", "strings");
				if (titleStr.len() > 0 || shortStr.len() > 0) {
					return m;
				}
				break;
			}

			local nextStr = Data.GetString("missflag", "miss_" + m + "_next", "", "strings");
			local nextM = m + 1;
			if (nextStr.len() > 0) {
				try {
					local nxt = nextStr.tointeger();
					if (nxt > 0) {
						nextM = nxt;
					}
				} catch (e) {
				}
			}
			m = nextM;
		}
		return 1;
	}

	function ShowAlertLevel() {
		return GetConfigInt("qs_show_alert_level", 0) != 0;
	}

	function HasMetaPropSafe(obj, name) {
		local mp = Object.Named(name);
		if (mp == 0) {
			return false;
		}
		return Object.HasMetaProperty(obj, mp);
	}

	function DescribeObj(obj) {
		if (obj <= 0 || !Object.Exists(obj)) {
			return "obj(" + obj + ")";
		}
		local name = Object.GetName(obj);
		if (name == null || name == "") {
			local arch = Object.Archetype(obj);
			if (arch != 0) {
				name = Object.GetName(arch);
			}
		}
		if (name == null || name == "") {
			name = "obj";
		}
		return name + " (" + obj + ")";
	}

	function IsActiveHostileAI(ai, player) {
		if (ai <= 0 || ai == player || !Object.Exists(ai)) {
			return false;
		}
		if (HasMetaPropSafe(ai, "M-KnockedOut") || HasMetaPropSafe(ai, "M-AI-Stasis")) {
			return false;
		}
		if (Property.Possessed(ai, "AI_Mode")) {
			local mode = Property.Get(ai, "AI_Mode");
			// 0 = Asleep, 5 = Dead
			if (mode == 0 || mode == 5) {
				return false;
			}
		}
		if (Property.Possessed(ai, "HitPoints") && Property.Get(ai, "HitPoints") <= 0) {
			return false;
		}
		if (Property.Possessed(ai, "AI_Team")) {
			// 0 = Good (player team), 1 = Neutral
			if (Property.Get(ai, "AI_Team") <= 1) {
				return false;
			}
		}
		if (Property.Possessed(ai, "NoStatDetect") && Property.Get(ai, "NoStatDetect")) {
			// Ignore training dummies / sparring partner
			return false;
		}
		return true;
	}

	function IsLivingRivalAI(ai, dest, player) {
		if (dest == player || dest <= 0 || !Object.Exists(dest)) {
			return false;
		}
		if (!Property.Possessed(dest, "AI_Team")) {
			return false;
		}
		local aiTeam = Property.Possessed(ai, "AI_Team") ? Property.Get(ai, "AI_Team") : 2;
		local destTeam = Property.Get(dest, "AI_Team");
		if (destTeam <= 1 || destTeam == aiTeam) {
			return false;
		}
		if (HasMetaPropSafe(dest, "M-KnockedOut")) {
			return false;
		}
		if (Property.Possessed(dest, "AI_Mode") && Property.Get(dest, "AI_Mode") == 5) {
			return false;
		}
		return true;
	}

	function HasExclusiveOtherAttack(ai, player) {
		local hasPlayerAttack = false;
		local hasOtherAttack = false;
		foreach (l in Link.GetAll("AIAttack", ai, 0)) {
			if (sLink(l).dest == player) {
				hasPlayerAttack = true;
			} else {
				hasOtherAttack = true;
			}
		}
		return (hasOtherAttack && !hasPlayerAttack);
	}

	function CheckRestrictions(player, actionLabel, isQuickLoad) {
		// 1. Health check (< configurable min HP % of difficulty MAX_HP)
		local hp = Property.Possessed(player, "HitPoints") ? Property.Get(player, "HitPoints") : 0;
		if (isQuickLoad && hp <= 0) {
			return null;
		}
		local maxHp = Property.Possessed(player, "MAX_HP") ? Property.Get(player, "MAX_HP") : 0;
		if (maxHp <= 0) {
			local diff = Quest.Exists("difficulty") ? Quest.Get("difficulty") : 2;
			if (diff == 0) {
				maxHp = 16;
			} else if (diff == 1) {
				maxHp = 13;
			} else {
				maxHp = 10;
			}
		}
		local minHpPct = GetConfigInt(isQuickLoad ? "ql_min_hp_pct" : "qs_min_hp_pct", 50);
		if (minHpPct < 0) {
			minHpPct = 0;
		} else if (minHpPct > 100) {
			minHpPct = 100;
		}
		local blockAlertLvl = GetConfigInt(isQuickLoad ? "ql_block_alert_level" : "qs_block_alert_level", 2);
		local lowHealth = (minHpPct > 0) && (hp * 100 < maxHp * minHpPct);

		// 2. Active combat and searching checks (controlled by blockAlertLvl 1..3; 0 or > 3 disables)
		local inCombat = false;
		local isSearching = false;
		local maxSearchAlert = 0;
		local triggerInfo = null;

		if (blockAlertLvl >= 1 && blockAlertLvl <= 3) {
			foreach (l in Link.GetAll("AIAttack", 0, player)) {
				local src = sLink(l).source;
				if (IsActiveHostileAI(src, player)) {
					inCombat = true;
					triggerInfo = "AIAttack from " + DescribeObj(src);
					break;
				}
			}

			if (!inCombat) {
				foreach (l in Link.GetAll("AITarget", 0, player)) {
					local src = sLink(l).source;
					if (IsActiveHostileAI(src, player)) {
						inCombat = true;
						triggerInfo = "AITarget from " + DescribeObj(src);
						break;
					}
				}
			}

			if (!inCombat) {
				local checked = {};
				local roots = ["Creature"];
				if (Object.Named("Robot") != 0) {
					roots.push("Robot");
				}
				foreach (root in roots) {
					foreach (ai in Object.GetDescendants(root)) {
						if (ai <= 0 || (ai in checked)) {
							continue;
						}
						checked[ai] <- true;
						if (!IsActiveHostileAI(ai, player)) {
							continue;
						}
						local aiMode = Property.Possessed(ai, "AI_Mode") ? Property.Get(ai, "AI_Mode") : 0;
						if (aiMode == 4 && !HasExclusiveOtherAttack(ai, player)) {
							inCombat = true;
							triggerInfo = "AI_Mode=Combat on " + DescribeObj(ai);
							break;
						}
					}
					if (inCombat) {
						break;
					}
				}
			}

			// 3. Active searching check via native AIInvest link + alert level (>= blockAlertLvl)
			foreach (l in Link.GetAll("AIInvest", 0, 0)) {
				local ai = sLink(l).source;
				local dest = sLink(l).dest;
				if (!IsActiveHostileAI(ai, player)) {
					continue;
				}
				if (IsLivingRivalAI(ai, dest, player)) {
					continue;
				}
				local alertLvl = AI.GetAlertLevel(ai);
				if (alertLvl < blockAlertLvl) {
					continue;
				}
				isSearching = true;
				if (alertLvl > maxSearchAlert) {
					maxSearchAlert = alertLvl;
					if (!inCombat) {
						triggerInfo = "AIInvest from " + DescribeObj(ai) + " -> " + DescribeObj(dest) + " alert=" + alertLvl;
					}
				}
			}

			if (blockAlertLvl == 1) {
				foreach (l in Link.GetAll("AIAwareness", 0, player)) {
					local ai = sLink(l).source;
					if (!IsActiveHostileAI(ai, player)) {
						continue;
					}
					local linkLvl = LinkTools.LinkGetData(l, "Level");
					local linkFlags = LinkTools.LinkGetData(l, "Flags");
					if (linkLvl < 1 || (linkFlags & 0x8) == 0) {
						continue;
					}
					local alertLvl = AI.GetAlertLevel(ai);
					if (alertLvl < 1) {
						continue;
					}
					isSearching = true;
					if (alertLvl > maxSearchAlert) {
						maxSearchAlert = alertLvl;
						if (!inCombat) {
							triggerInfo = "AIAwareness(LOS) from " + DescribeObj(ai) + " alert=" + alertLvl;
						}
					}
				}
			}
		}

		print("[QSRestrict] Check (" + actionLabel + "): HP=" + hp + "/" + maxHp + " (minPct=" + minHpPct + ") searching=" + isSearching + (isSearching ? ("(a-lvl-" + maxSearchAlert + ")") : "") + " combat=" + inCombat + " (blockAlert=" + blockAlertLvl + ")");

		if (!lowHealth && !inCombat && !isSearching) {
			return null;
		}

		if (triggerInfo != null) {
			print("[QSRestrict] Triggered by: " + triggerInfo);
		}

		local reasons = [];
		if (lowHealth) {
			reasons.push("HP below " + minHpPct + "%");
		}
		if (inCombat) {
			reasons.push("[DANGER]");
		} else if (isSearching) {
			if (ShowAlertLevel()) {
				reasons.push("[CAUTION] (" + maxSearchAlert + ")");
			} else {
				reasons.push("[CAUTION]");
			}
		}

		local msg = "Blocked: " + reasons[0];
		for (local i = 1; i < reasons.len(); i++) {
			msg += ", " + reasons[i];
		}
		return msg;
	}

	function UpdateIronManState() {
		PublishIntFlag("pubModActive", "ci_mod_active", 1);

		local player = Object.Named("Player");
		if (!player || !Object.Exists(player)) {
			return;
		}

		local st = g_QSRestrictState;
		local simTime = Engine.SimTime();
		local hp = Property.Possessed(player, "HitPoints") ? Property.Get(player, "HitPoints") : 0;
		local diff = Quest.Exists("difficulty") ? Quest.Get("difficulty") : 2;

		local reloaded = (
			!st.initialized ||
			player != st.lastPlayer ||
			simTime < st.lastSimTime ||
			(st.lastSimTime >= 0 && simTime - st.lastSimTime > 5000)
		);
		st.lastPlayer = player;
		st.lastSimTime = simTime;

		if (reloaded) {
			st.initialized = true;
			st.loggedWindowClosed = false;
			PublishIntFlag("pubStartMiss", "ci_im_start_miss", ResolveCampaignStartMission());
		}

		local inStartWindow = (hp > 0 && simTime < 15000);
		if (st.missionStartCanSave && !inStartWindow && !st.loggedWindowClosed && GetIronManMode() == 1) {
			st.loggedWindowClosed = true;
			print("[QSRestrict] Iron Man (Mission): mission-start save window closed (simTime=" + simTime + "ms).");
		}
		st.missionStartCanSave = inStartWindow;

		local mode = GetIronManMode();
		local canSave = 1;
		if (mode == 2) {
			canSave = 0;
		} else if (mode == 1) {
			canSave = inStartWindow ? 1 : 0;
		}
		PublishIntFlag("pubCanSave", "ci_im_can_save", canSave);
		PublishIntFlag("pubDiff", "ci_im_diff", diff);
	}

	function HandleActionAttempt(flagName, cmdName, actionLabel, isQuickLoad) {
		Debug.Command("unset", flagName);
		local ironMan = GetIronManMode();
		if (ironMan == 2) {
			DarkUI.TextMessage("Blocked: Iron Man (Campaign)", 3000);
			print("[QSRestrict] Blocked " + cmdName + ": Iron Man (Campaign)");
			return;
		}
		if (ironMan == 1) {
			if (isQuickLoad) {
				DarkUI.TextMessage("Blocked: Iron Man (Mission)", 3000);
				print("[QSRestrict] Blocked " + cmdName + ": Iron Man (Mission)");
				return;
			}
			UpdateIronManState();
			if (!g_QSRestrictState.missionStartCanSave) {
				DarkUI.TextMessage("Blocked: Iron Man (Mission)", 3000);
				print("[QSRestrict] Blocked " + cmdName + ": Iron Man (Mission - past mission start)");
				return;
			}
			print("[QSRestrict] Iron Man (Mission): allowed mission-start " + cmdName);
			Debug.Command(cmdName);
			return;
		}

		local enabled = GetConfigInt(isQuickLoad ? "ql_block_enabled" : "qs_block_enabled", 1) != 0;
		if (!enabled) {
			print("[QSRestrict] " + actionLabel + " blocking disabled -> executing " + cmdName);
			Debug.Command(cmdName);
			return;
		}
		local player = Object.Named("Player");
		if (!player || !Object.Exists(player)) {
			Debug.Command(cmdName);
			return;
		}

		local blockMsg = CheckRestrictions(player, actionLabel, isQuickLoad);
		if (blockMsg != null) {
			DarkUI.TextMessage(blockMsg, 3000);
			print("[QSRestrict] Blocked " + cmdName + ": " + blockMsg);
		} else {
			print("[QSRestrict] Allowed " + cmdName + " -> executing " + cmdName);
			Debug.Command(cmdName);
		}
	}

	function DrawHUD() {
		try {
			UpdateIronManState();
			if (!Engine.ConfigIsDefined("qs_hook")) {
				ArmHook();
			}
			if (Engine.ConfigIsDefined("qs_attempt_quick_save")) {
				HandleActionAttempt("qs_attempt_quick_save", "quick_save", "Quicksave", false);
			}
			if (Engine.ConfigIsDefined("qs_attempt_quick_load")) {
				HandleActionAttempt("qs_attempt_quick_load", "quick_load", "Quickload", true);
			}
		} catch (e) {
			print("[QSRestrict] Error in DrawHUD: " + e);
		}
	}
}

g_QSRestrictOverlay <- QSRestrictOverlay();
Debug.Command("unset", "qs_attempt_quick_save");
Debug.Command("unset", "qs_attempt_quick_load");
Debug.Command("set", "ci_mod_active 1");
g_QSRestrictState.pubModActive = 1;
g_QSRestrictOverlay.ArmHook();
DarkOverlay.AddHandler(g_QSRestrictOverlay);
print("[QSRestrict] Commitment Issues v2.0.0-beta.1 registered (action hook armed).");
