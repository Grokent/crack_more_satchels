using System;
using System.Collections.Generic;
using System.Reflection;
using System.Reflection.Emit;
using BepInEx;
using BepInEx.Logging;
using HarmonyLib;

namespace CrackHotbar8
{
    /// <summary>
    /// Raises the story-mode hotbar slot cap from 4 to 8.
    ///
    /// Vanilla already ships eight HotbarSlotUI widgets and keybinds for
    /// Slot1..Slot8; the only thing stopping them from being used is the
    /// 4-slot cap in HotbarSlots and the satchel "max slots" tip.
    /// </summary>
    [BepInPlugin(Guid, "CRACK - 8 Hotbar Slots", Version)]
    public sealed class Hotbar8Plugin : BaseUnityPlugin
    {
        public const string Guid = "crack.hotbar8";
        public const string Version = "1.1.3";

        internal const int SlotLimit = 8;

        internal static ManualLogSource Log;

        private void Awake()
        {
            Log = Logger;

            try
            {
                var harmony = new Harmony(Guid);
                harmony.PatchAll(typeof(Hotbar8Patches));
                Logger.LogInfo($"8-slot hotbar loaded (limit {SlotLimit}); keys 1-8 select slots 1-8.");
            }
            catch (Exception e)
            {
                Logger.LogError($"Failed to apply hotbar patches: {e}");
            }
        }
    }

    internal static class Hotbar8Patches
    {
        /// <summary>
        /// Backing store of HotbarSlots. Used to add slots past the vanilla
        /// 2..4 range without duplicating the whole method in a transpiler.
        /// </summary>
        private static readonly FieldInfo UnlockedField =
            AccessTools.Field(typeof(HotbarSlots), "_unlocked");

        private static readonly AccessTools.FieldRef<Dictionary<ulong, int>> UnlockedRef =
            AccessTools.StaticFieldRefAccess<Dictionary<ulong, int>>(UnlockedField);

        [HarmonyPatch(typeof(HotbarSlots), "get_Max")]
        [HarmonyPostfix]
        private static void MaxPostfix(ref int __result)
        {
            // Vanilla returns 4 in story mode and 8 in incremental mode.
            // Make both modes agree with the patched cap.
            __result = Hotbar8Plugin.SlotLimit;
        }

        /// <summary>
        /// Vanilla ServerAddSlot() returns false once the player has 4 slots.
        /// Let vanilla handle 2->3 and 3->4, then extend 4->8 ourselves.
        /// </summary>
        [HarmonyPatch(typeof(HotbarSlots), nameof(HotbarSlots.ServerAddSlot))]
        [HarmonyPrefix]
        private static bool ServerAddSlotPrefix(ulong steamId, ref bool __result)
        {
            try
            {
                if (steamId == 0UL)
                {
                    __result = false;
                    return false;
                }

                int current = HotbarSlots.Get(steamId);
                if (current >= Hotbar8Plugin.SlotLimit)
                {
                    __result = false;
                    return false;
                }

                if (current < 4)
                {
                    // Vanilla path: 2->3, 3->4.
                    return true;
                }

                Dictionary<ulong, int> unlocked = UnlockedRef();
                if (unlocked == null)
                {
                    __result = false;
                    return false;
                }

                unlocked[steamId] = current + 1;
                __result = true;
                return false;
            }
            catch (Exception e)
            {
                Hotbar8Plugin.Log?.LogWarning($"ServerAddSlot patch failed, falling back to vanilla: {e}");
                return true;
            }
        }

        /// <summary>
        /// Vanilla clamps saved slot counts to 4 on load, which would silently
        /// throw away slots 5..8 after a reload. Re-apply 2..8 after it runs.
        /// </summary>
        [HarmonyPatch(typeof(HotbarSlots), nameof(HotbarSlots.LoadSaveData))]
        [HarmonyPostfix]
        private static void LoadSaveDataPostfix(HotbarSlotsSaveData data)
        {
            if (data == null || data.version == 0 || data.players == null)
            {
                return;
            }

            try
            {
                Dictionary<ulong, int> unlocked = UnlockedRef();
                if (unlocked == null)
                {
                    return;
                }

                foreach (HotbarSlotsEntry player in data.players)
                {
                    if (player.steamId != 0UL)
                    {
                        unlocked[player.steamId] = Math.Min(
                            Math.Max(player.slots, 2),
                            Hotbar8Plugin.SlotLimit);
                    }
                }
            }
            catch (Exception e)
            {
                Hotbar8Plugin.Log?.LogWarning($"LoadSaveData patch failed: {e}");
            }
        }

        /// <summary>
        /// SatchelInteractable.CanInteract() hides the "wear" interaction at
        /// 4 slots. Retarget that constant so satchels can be worn up to 8.
        /// </summary>
        [HarmonyPatch(typeof(SatchelInteractable), "CanInteract")]
        [HarmonyTranspiler]
        private static IEnumerable<CodeInstruction> SatchelCanInteractTranspiler(
            IEnumerable<CodeInstruction> instructions)
        {
            return ReplaceFourWithEight(instructions);
        }

        /// <summary>
        /// SatchelItem.OnPickUp() shows the "all 4 slots" tip at >= 4.
        /// Retarget that constant to the new cap so the tip only appears at 8.
        /// </summary>
        [HarmonyPatch(typeof(SatchelItem), "OnPickUp")]
        [HarmonyTranspiler]
        private static IEnumerable<CodeInstruction> SatchelOnPickUpTranspiler(
            IEnumerable<CodeInstruction> instructions)
        {
            return ReplaceFourWithEight(instructions);
        }

        private static IEnumerable<CodeInstruction> ReplaceFourWithEight(
            IEnumerable<CodeInstruction> instructions)
        {
            bool replaced = false;

            foreach (CodeInstruction instruction in instructions)
            {
                if (instruction.opcode == OpCodes.Ldc_I4_4)
                {
                    // These vanilla methods have no branches into the
                    // constant, so a fresh instruction is safe.
                    yield return new CodeInstruction(OpCodes.Ldc_I4_8);
                    replaced = true;
                }
                else
                {
                    yield return instruction;
                }
            }

            if (!replaced)
            {
                Hotbar8Plugin.Log?.LogWarning(
                    "A patched method no longer contains the 4-slot constant; " +
                    "the hotbar limit may be partially enforced.");
            }
        }
    }
}
