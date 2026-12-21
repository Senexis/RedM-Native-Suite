-- Lint settings for every Lua file in the repository. Run `lua5.4 tools/lint.lua`,
-- not luacheck directly: luacheck can't read CfxLua's `name` hashes, and the
-- wrapper turns them into numbers. Resources run as CfxLua 5.4 under RedM. Natives
-- are listed by name so a typo in one is caught; add a native here the first time
-- the code calls it.

std = "lua54+cfx+rdr3"
-- No line length limit: long strings and calls stay on one line.
max_line_length = false
exclude_files = { "**/fxmanifest.lua" }

stds.cfx = {
    read_globals = {
        -- CfxLua runtime
        "AddEventHandler",
        "Citizen",
        "CreateThread",
        "DeleteResourceKvp",
        "exports",
        "GetConvar",
        "GetConvarInt",
        "GetCurrentResourceName",
        "GetInvokingResource",
        "GetNumResourceMetadata",
        "GetResourceKvpInt",
        "GetResourceKvpString",
        "GetResourceState",
        "IsDuplicityVersion",
        "GetSoundId",
        "joaat",
        "json",
        "LoadResourceFile",
        "RegisterCommand",
        "RegisterNetEvent",
        "RemoveEventHandler",
        "ReleaseSoundId",
        "SaveResourceFile",
        "SetResourceKvp",
        "SetResourceKvpInt",
        "source",
        "StopSoundWithId",
        "TriggerEvent",
        "TriggerServerEvent",
        "vector2",
        "vector3",
        "vector4",
        "Wait",
        string = { fields = { "blob" } },
        os = { fields = { "nanotime" } },
    },
}

stds.rdr3 = {
    read_globals = {
        "ActivateInteriorEntitySet",
        "AddAmbientAvoidanceRestriction",
        "AddAmbientSpawnRestriction",
        "AddAmmoToPed",
        "AddAmmoToPedByType",
        "AddBoxVolumeToVolumeAggregate",
        "AddCylinderVolumeToVolumeAggregate",
        "AddDoorToSystemNew",
        "AddNavmeshBlockingVolume",
        "AddPropToMinimap",
        "AddScenarioBlockingArea",
        "AddSphereVolumeToVolumeAggregate",
        "AddTextEntry",
        "AnimpostfxPlay",
        "AnimpostfxStop",
        "ApplyForceToEntity",
        "ApplyShopItemToPed",
        "AttachAnimSceneToEntityPreservingLocation",
        "BgDisplayText",
        "BgSetTextColor",
        "BgSetTextScale",
        "BlipAddForCoords",
        "BusyspinnerIsOn",
        "BusyspinnerOff",
        "BusyspinnerSetText",
        "CamCreate",
        "CamDestroy",
        "CancelOnscreenKeyboard",
        "CanLaunchUiappByHashWithEntry",
        "ChangePedStamina",
        "ClearAmbientZoneListState",
        "ClearAmbientZoneState",
        "ClearArea",
        "ClearFocus",
        "ClearPedBloodDamage",
        "ClearPedDamageDecalByZone",
        "ClearPedEnvDirt",
        "ClearPedSecondaryTask",
        "ClearPedTargetActionDisableFlag",
        "ClearPedTasks",
        "ClearPedTasksImmediately",
        "ClearPedWetness",
        "ClearTimecycleModifier",
        "CloseAllUiapps",
        "CloseAllUiappsImmediate",
        "CloseUiapp",
        "CloseUiappByHash",
        "CloseUiappImmediate",
        "CreateAnimScene",
        "CreateCam",
        "CreateCamera",
        "CreateFakeMpGamerTag",
        "CreateGuardZone",
        "CreateModelHide",
        "CreateObject",
        "CreateObjectNoOffset",
        "CreatePed",
        "CreateScenarioPointHash",
        "CreateSwatchTextureDict",
        "CreateVarString",
        "CreateVehicle",
        "CreateVolumeCylinder",
        "CreateVolumeSphere",
        "CreateWeaponObject",
        "DatabindingAddDataBool",
        "DatabindingAddDataBoolFromPath",
        "DatabindingAddDataContainer",
        "DatabindingAddDataContainerFromPath",
        "DatabindingAddDataFloat",
        "DatabindingAddDataGangId",
        "DatabindingAddDataHash",
        "DatabindingAddDataInt",
        "DatabindingAddDataPosseId",
        "DatabindingAddDataString",
        "DatabindingAddDataStringFromPath",
        "DatabindingAddUiItemList",
        "DatabindingAddUiItemListFromPath",
        "DatabindingClearBindingArray",
        "DatabindingGetArrayCount",
        "DatabindingGetDataContainerFromChildIndex",
        "DatabindingGetDataContainerFromPath",
        "DatabindingGetItemContextByIndex",
        "DatabindingInsertUiItemToListFromContextHashAlias",
        "DatabindingInsertUiItemToListFromContextStringAlias",
        "DatabindingInsertUiItemToListFromPathStringAlias",
        "DatabindingIsEntryValid",
        "DatabindingReadDataBool",
        "DatabindingReadDataHashStringFromParent",
        "DatabindingReadDataIntFromParent",
        "DatabindingReadFloat",
        "DatabindingReadHash",
        "DatabindingReadInt",
        "DatabindingRemoveBindingArrayItemByDataContextId",
        "DatabindingRemoveDataEntry",
        "DatabindingSetTemplatedUiItemHashAlias",
        "DatabindingSetTemplatedUiItemListSize",
        "DatabindingWriteDataBoolFromParent",
        "DatabindingWriteDataGangId",
        "DatabindingWriteDataHashStringFromParent",
        "DatabindingWriteDataIntFromParent",
        "DatabindingWriteDataPosseId",
        "DatabindingWriteDataScriptVariables",
        "DatabindingWriteStringFromParent",
        "DeactivateInteriorEntitySet",
        "DeleteAnimScene",
        "DeleteEntity",
        "DeleteScenarioPoint",
        "DeleteVolume",
        "DestroyCam",
        "DestroySwatchTextureDict",
        "DisableAllControlActions",
        "DisableCinematicModeThisFrame",
        "DisableControlAction",
        "DisableHudContext",
        "DisableStaticVegModifier",
        "DisplayHud",
        "DisplayOnscreenKeyboard",
        "DisplayRadar",
        "DisplayText",
        "DoesAnimSceneExist",
        "DoesCamExist",
        "DoesCurrentLanguageSupportCondensedStyle",
        "DoesEntityExist",
        "DoesScenarioPointExist",
        "DoesStreamedTxdExist",
        "DoesTextLabelExist",
        "DoorSystemForceShut",
        "DoorSystemGetDoorState",
        "DoorSystemSetAutomaticRate",
        "DoorSystemSetDoorState",
        "DoorSystemSetOpenRatio",
        "DoScreenFadeIn",
        "DoScreenFadeOut",
        "DrawLine",
        "DrawRect",
        "DrawSprite",
        "EnableAttributeCoreOverpower",
        "EnableAttributeOverpower",
        "EnableHudContext",
        "EnableHudContextThisFrame",
        "EnableStaticVegModifier",
        "EquipMetaPedOutfitPreset",
        "EventsUiIsPending",
        "EventsUiPopMessage",
        "FindModelForItem",
        "ForceLightningFlashAtCoords",
        "ForcePedAiAndAnimationUpdate",
        "FreezeEntityPosition",
        "GenerateSwatchTexture",
        "GetActivePlayers",
        "GetAnimScenePhase",
        "GetClockHours",
        "GetClosestVehicleNodeWithHeading",
        "GetClockMinutes",
        "GetControlNormal",
        "GetCurrentLanguage",
        "GetCurrentPedWeapon",
        "GetDisabledControlHowLongAgo",
        "GetDisabledControlNormal",
        "GetEntityCoords",
        "GetEntityForwardVector",
        "GetEntityHeading",
        "GetEntityHealth",
        "GetEntityHeightAboveGround",
        "GetEntityMaxHealth",
        "GetEntityModel",
        "GetEntityRotation",
        "GetEntitySpeed",
        "GetEntitySpeedVector",
        "GetFrameTime",
        "GetGameplayCamCoord",
        "GetGameplayCamRelativeHeading",
        "GetGameplayCamRelativePitch",
        "GetGameplayCamRot",
        "GetGamePool",
        "GetGameTimer",
        "GetGroundZAndNormalFor_3dCoord",
        "GetGroundZFor_3dCoord",
        "GetInteriorAtCoords",
        "GetInteriorAtCoordsWithTypehash",
        "GetInteriorFromEntity",
        "GetItemInteractionEntityFromPed",
        "GetItemInteractionState",
        "GetMapZoneAtCoords",
        "GetMount",
        "GetNamedRendertargetRenderId",
        "GetNetworkTime",
        "GetNetworkTimeAccurate",
        "GetOffsetFromEntityInWorldCoords",
        "GetOnscreenKeyboardResult",
        "GetPedBoneCoords",
        "GetPedConfigFlag",
        "GetPedCrouchMovement",
        "GetPedInDraftHarness",
        "GetPedInVehicleSeat",
        "GetPedIsBeingGrappled",
        "GetPedIsGrappling",
        "GetPlayerFromServerId",
        "GetPlayerInteractionTargetEntity",
        "GetPlayerName",
        "GetPlayerPed",
        "GetPlayerServerId",
        "GetPlayerTargetEntity",
        "GetPropForScenarioPoint",
        "GetScenarioPointPedIsUsing",
        "GetScreenCoordFromWorldCoord",
        "GetShapeTestResult",
        "GetStringFromHashKey",
        "GetSystemTime",
        "GetUiappCurrentActivityByHash",
        "GetVehicleMaxNumberOfPassengers",
        "GetVehiclePedIsIn",
        "GetWaypointCoords",
        "GetWeaponComponentTypeModel",
        "GetWeaponScale",
        "GiveWeaponComponentToEntity",
        "GiveWeaponToPed",
        "HasAnimDictLoaded",
        "HasAnimEventFired",
        "HasCollisionLoadedAroundEntity",
        "HasModelLoaded",
        "HasPedGotWeapon",
        "HasStreamedTextureDictLoaded",
        "HasStreamedTxdLoaded",
        "HasWeaponAssetLoaded",
        "HidePedWeapons",
        "HolsterPedWeapons",
        "InventoryGetInventoryItemDescriptionHash",
        "IsAnimSceneInSection",
        "IsAnimSceneFinished",
        "IsAnimSceneLoaded",
        "IsAnimSceneMetadataLoaded",
        "IsAnimScenePlaybackListPhaseActive",
        "IsAnimScenePlaybackListPhaseLoaded",
        "IsAnimSceneRunning",
        "IsAnyUiappActive",
        "IsAnyUiappRunning",
        "IsAttributeCoreOverpowered",
        "IsCamDataDictLoaded",
        "IsCameraAvailable",
        "IsCamShaking",
        "IsCinematicCamRendering",
        "IsControlEnabled",
        "IsControlJustPressed",
        "IsControlJustReleased",
        "IsControlPressed",
        "IsDisabledControlJustPressed",
        "IsDisabledControlJustReleased",
        "IsDisabledControlPressed",
        "IsDoorRegisteredWithSystem",
        "IsDraftVehicle",
        "IsEntityAMissionEntity",
        "IsEntityAPed",
        "IsEntityAttached",
        "IsEntityDead",
        "IsEntityPlayingAnim",
        "IsEntityVisible",
        "IsInteriorEntitySetActive",
        "IsInteriorReady",
        "IsIplActiveHash",
        "IsLoadSceneActive",
        "IsLoadSceneLoaded",
        "IsModelAPed",
        "IsModelAVehicle",
        "IsModelInCdimage",
        "IsModelValid",
        "IsNamedRendertargetLinked",
        "IsNamedRendertargetRegistered",
        "IsPauseMenuActive",
        "IsPedAPlayer",
        "IsPedArmed",
        "IsPedCarryingSomething",
        "IsPedClimbing",
        "IsPedCuffed",
        "IsPedDeadOrDying",
        "IsPedFalling",
        "IsPedGettingIntoAVehicle",
        "IsPedHangingOnToVehicle",
        "IsPedHogtied",
        "IsPedHogtying",
        "IsPedHuman",
        "IsPedInAnyVehicle",
        "IsPedInVehicle",
        "IsPedIncapacitated",
        "IsPedInCover",
        "IsPedInjured",
        "IsPedInMeleeCombat",
        "IsPedLassoed",
        "IsPedMale",
        "IsPedOnMount",
        "IsPedPerformingMeleeAction",
        "IsPedRagdoll",
        "IsPedRunning",
        "IsPedRunningInspectionTask",
        "IsPedRunningTaskItemInteraction",
        "IsPedSliding",
        "IsPedSprinting",
        "IsPedSwimming",
        "IsPedSwimmingUnderWater",
        "IsPedUsingAnyScenario",
        "IsRawKeyPressed",
        "IsScenarioGroupEnabled",
        "IsScreenFadedOut",
        "IsScreenFadingOut",
        "IsThisModelAHorse",
        "IsUiappRunning",
        "IsUiappRunningByHash",
        "IsUiappTransitioningByHash",
        "IsUsingKeyboardAndMouse",
        "IsValidInterior",
        "IsVehicleSeatFree",
        "IsWaypointActive",
        "IsWeaponAGun",
        "IsWeaponBow",
        "IsWeaponMeleeWeapon",
        "IsWeaponOneHanded",
        "IsWeaponPistol",
        "IsWeaponRepeater",
        "IsWeaponRevolver",
        "IsWeaponRifle",
        "IsWeaponShotgun",
        "IsWeaponTwoHanded",
        "IsWeaponValid",
        "ItemdatabaseDoesItemHaveTag",
        "ItemdatabaseIsBundleValid",
        "ItemdatabaseIsKeyValid",
        "ItemdatabaseIsShopLayoutKeyValid",
        "ItemdatabaseLocalizationGetNumValues",
        "ItemdatabaseLocalizationGetValue",
        "LaunchUiappByHashWithEntry",
        "LaunchUiappWithEntry",
        "LinkNamedRendertarget",
        "LoadAnimScene",
        "LoadCameraDataDict",
        "LoadSceneStartSphere",
        "LoadSceneStop",
        "MapDiscoverRegion",
        "MapDiscoverySetEnabled",
        "ModifyInfiniteTrailVision",
        "NavmeshActivateSwap",
        "NavmeshDeactivateSwap",
        "NetworkClearClockTimeOverride",
        "NetworkClockTimeOverride",
        "NetworkDoesNetworkIdExist",
        "NetworkGetEntityFromNetworkId",
        "NetworkGetEntityIsNetworked",
        "NetworkGetNetworkIdFromEntity",
        "NetworkResurrectLocalPlayer",
        "NetworkSetInSpectatorMode",
        "NetworkSpawnConfigAddExclusionVolume",
        "NetworkSpawnConfigRemoveExclusionVolume",
        "NextOnscreenKeyboardResultWillDisplayUsingTheseFonts",
        "PinInteriorInMemory",
        "PlaceEntityOnGroundProperly",
        "PlaceObjectOnGroundProperly",
        "PlayerId",
        "PlayerPedId",
        "PlaySoundFrontendWithSoundId",
        "PointCamAtCoord",
        "PointerIsLeftButtonJustReleased",
        "PrepareSoundset",
        "RegisterInteractionLockonPrompt",
        "RegisterNamedRendertarget",
        "ReleaseAnimScenePlayList",
        "ReleaseNamedRendertarget",
        "RemoveAllPedWeapons",
        "RemoveAmbientAvoidanceRestriction",
        "RemoveAmbientSpawnRestriction",
        "RemoveAnimDict",
        "RemoveAnimSceneEntity",
        "RemoveBlip",
        "RemoveDoorFromSystem",
        "RemoveGuardZone",
        "RemoveIplHash",
        "RemoveModelHide",
        "RemoveNavmeshBlockingVolume",
        "RemovePropFromMinimap",
        "RemoveRoadNodeSpeedZone",
        "RemoveScenarioBlockingArea",
        "RemoveWeaponComponentFromPed",
        "RemoveWeaponComponentFromWeaponObject",
        "RenderScriptCams",
        "RequestAnimDict",
        "RequestAnimScenePlayList",
        "RequestCollisionAtCoord",
        "RequestIplHash",
        "RequestModel",
        "RequestStreamedTextureDict",
        "RequestStreamedTxd",
        "RequestUiappTransitionByHash",
        "RequestWeaponAsset",
        "ResetEntityAlpha",
        "ResetObjectVelocity",
        "RestorePlayerStamina",
        "ResurrectPed",
        "SecondarySpecialAbilitySetActive",
        "SecondarySpecialAbilitySetDisabled",
        "SetActiveGunSpinningEquipKitEmoteTwirl",
        "SetActiveGunSpinningKitEmoteTwirl",
        "SetAmbientZoneListStatePersistent",
        "SetAmbientZoneStatePersistent",
        "SetAnimSceneBool",
        "SetAnimSceneEntity",
        "SetAnimSceneOrigin",
        "SetAnimScenePlayList",
        "SetAntiGriefVolumeBlocksHorse",
        "SetAntiGriefVolumeBlocksPlayer",
        "SetAttributeCoreValue",
        "SetBlipCoords",
        "SetBlipName",
        "SetBlipScale",
        "SetBlipSprite",
        "SetBlockingOfNonTemporaryEvents",
        "SetCamActive",
        "SetCamActiveWithInterp",
        "SetCamCoord",
        "SetCamFocusDistance",
        "SetCamFov",
        "SetCamParams",
        "SetCamRot",
        "SetControlContext",
        "SetCurrentPedWeapon",
        "SetDraftVehicleAnimalsCanDetach",
        "SetDraftVehicleYokeCanBreak",
        "SetEnableHandcuffs",
        "SetEntityAlpha",
        "SetEntityAsMissionEntity",
        "SetEntityAsNoLongerNeeded",
        "SetEntityCanBeDamaged",
        "SetEntityCarryingFlag",
        "SetEntityCollision",
        "SetEntityCoords",
        "SetEntityCoordsAndHeading",
        "SetEntityCoordsNoOffset",
        "SetEntityHeading",
        "SetEntityHealth",
        "SetEntityInvincible",
        "SetEntityRotation",
        "SetEntityVelocity",
        "SetEntityVisible",
        "SetEveryoneIgnorePlayer",
        "SetFocusPosAndVel",
        "SetGameplayCamRelativeHeading",
        "SetGameplayCamRelativePitch",
        "SetGuardZonePosition",
        "SetGuardZoneVolumeRegistrationEnd",
        "SetGuardZoneVolumeRegistrationStart",
        "SetGuardZoneVolumeRestricted",
        "SetGuardZoneVolumeThreat",
        "SetGuardZoneVolumeWarning",
        "SetGuarmaWorldhorizonActive",
        "SetMapdatacullboxEnabled",
        "SetMinimapZone",
        "SetModelAsNoLongerNeeded",
        "SetMouseCursorStyle",
        "SetMouseCursorThisFrame",
        "SetMpGamerTagVisibility",
        "SetPausemapCoordsWithRadius",
        "SetPedAccuracy",
        "SetPedBlackboardBool",
        "SetPedCanBeIncapacitated",
        "SetPedCanBeLassoed",
        "SetPedCanRagdoll",
        "SetPedCombatAttributes",
        "SetPedConfigFlag",
        "SetPedCrouchMovement",
        "SetPedDamageCleanliness",
        "SetPedDrunkness",
        "SetPedFleeAttributes",
        "SetPedInfiniteAmmo",
        "SetPedInfiniteAmmoClip",
        "SetPedIntoVehicle",
        "SetPedKeepTask",
        "SetPedMotivation",
        "SetPedMoveRateOverride",
        "SetPedOntoMount",
        "SetPedResetFlag",
        "SetPedTargetActionDisableFlag",
        "SetPedToRagdoll",
        "SetPlayerControl",
        "SetPlayerInvincible",
        "SetPlayerMeleeWeaponDamageModifier",
        "SetPlayerModel",
        "SetProxyInteriorIndexArtificialLightsState",
        "SetRandomOutfitVariation",
        "SetScenarioGroupEnabled",
        "SetScenarioGroupEnabledHash",
        "SetScenarioPointFlag",
        "SetScriptedCameraIsFirstPersonThisFrame",
        "SetScriptGfxDrawOrder",
        "SetSnowCoverageType",
        "SetStaticEmitterEnabled",
        "SetStreamedTextureDictAsNoLongerNeeded",
        "SetStreamedTxdAsNoLongerNeeded",
        "SetSuperJumpThisFrame",
        "SetTextCentre",
        "SetTextColor",
        "SetTextRenderId",
        "SetTextScale",
        "SetTimecycleModifier",
        "SetVehicleFixed",
        "SetVehicleForwardSpeed",
        "SetVehicleOnGroundProperly",
        "SetVolumeRelationship",
        "SetWeaponDamage",
        "SetWeaponDegradation",
        "SetWeaponDirt",
        "SetWeaponScale",
        "SetWeaponSoot",
        "SetWeatherType",
        "SetWindSpeed",
        "SetWorldWaterType",
        "ShakeCam",
        "ShakeGameplayCam",
        "ShootSingleBulletBetweenCoords",
        "SpecialAbilityRestoreByAmount",
        "StartAnimScene",
        "StartAudioSceneset",
        "StartEntityFire",
        "StartShapeTestRay",
        "StartTaskItemInteraction",
        "StopAudioSceneset",
        "StopCamPointing",
        "StopCamShaking",
        "StopGameplayCamShaking",
        "TaskCombatPed",
        "TaskEnterAnimScene",
        "TaskLeaveAnyVehicle",
        "TaskLeaveVehicle",
        "TaskLookAtEntity",
        "TaskPlayAnim",
        "TaskPlayEmoteWithHash",
        "TaskSmartFleePed",
        "TaskStartScenarioInPlaceHash",
        "TaskTurnPedToFaceEntity",
        "TaskUseScenarioPoint",
        "TextBlockDelete",
        "TextBlockIsLoaded",
        "TextBlockRequest",
        "UiFeedClearChannel",
        "UiFeedClearHelpTextFeed",
        "UiFeedGetMessageState",
        "UiFeedGetCurrentMessage",
        "UiStickyFeedClearMessage",
        "UiStickyFeedIsAlertScreenActive",
        "UiflowblockEnter",
        "UiflowblockIsLoaded",
        "UiflowblockRequest",
        "UiPromptAddGroupLink",
        "UiPromptAddGroupReturnLink",
        "UiPromptClearHorizontalOrientation",
        "UiPromptClearPromptPriorityPreference",
        "UiPromptContextSetPoint",
        "UiPromptContextSetRadius",
        "UiPromptContextSetVolume",
        "UiPromptCreate",
        "UiPromptDelete",
        "UiPromptDisablePromptsThisFrame",
        "UiPromptDisablePromptTypeThisFrame",
        "UiPromptDoesAmbientGroupExist",
        "UiPromptEnablePromptTypeThisFrame",
        "UiPromptFilterClear",
        "UiPromptGetGroupActivePage",
        "UiPromptGetGroupIdForScenarioPoint",
        "UiPromptGetGroupIdForTargetEntity",
        "UiPromptGetMashModeProgress",
        "UiPromptGetProgress",
        "UiPromptGetUrgentPulsingEnabled",
        "UiPromptHasHoldAutoFillMode",
        "UiPromptHasHoldMode",
        "UiPromptHasHoldModeCompleted",
        "UiPromptHasManualMashMode",
        "UiPromptHasMashMode",
        "UiPromptHasMashModeCompleted",
        "UiPromptHasMashModeFailed",
        "UiPromptHasMashModeJustPressed",
        "UiPromptHasPressedTimedModeCompleted",
        "UiPromptHasPressedTimedModeFailed",
        "UiPromptHasStandardModeCompleted",
        "UiPromptIsActive",
        "UiPromptIsControlActionActive",
        "UiPromptIsEnabled",
        "UiPromptIsHoldModeRunning",
        "UiPromptIsJustPressed",
        "UiPromptIsJustReleased",
        "UiPromptIsPressed",
        "UiPromptIsReleased",
        "UiPromptIsValid",
        "UiPromptRegisterBegin",
        "UiPromptRegisterEnd",
        "UiPromptRemoveGroup",
        "UiPromptRestartModes",
        "UiPromptSetAllowedAction",
        "UiPromptSetAttribute",
        "UiPromptSetBeatMode",
        "UiPromptSetBeatModeGrayedOut",
        "UiPromptSetControlAction",
        "UiPromptSetEnabled",
        "UiPromptSetGroup",
        "UiPromptSetHoldIndefinitelyMode",
        "UiPromptSetHoldMode",
        "UiPromptSetManualResolved",
        "UiPromptSetMashAutoFillMode",
        "UiPromptSetMashIndefinitelyMode",
        "UiPromptSetMashManualCanFailMode",
        "UiPromptSetMashManualMode",
        "UiPromptSetMashManualModeDecaySpeed",
        "UiPromptSetMashManualModeIncreasePerPress",
        "UiPromptSetMashManualModePressedGrowthSpeed",
        "UiPromptSetMashMode",
        "UiPromptSetMashWithResistanceCanFailMode",
        "UiPromptSetMashWithResistanceMode",
        "UiPromptSetOrderingAsInputType",
        "UiPromptSetPressedTimedMode",
        "UiPromptSetPriority",
        "UiPromptSetPromptPriorityPreference",
        "UiPromptSetRegisterHorizontalOrientation",
        "UiPromptSetRotateMode",
        "UiPromptSetSpinnerPosition",
        "UiPromptSetSpinnerSpeed",
        "UiPromptSetStandardizedHoldMode",
        "UiPromptSetStandardMode",
        "UiPromptSetTag",
        "UiPromptSetTargetMode",
        "UiPromptSetTargetModeProgress",
        "UiPromptSetTargetModeTarget",
        "UiPromptSetText",
        "UiPromptSetTransportMode",
        "UiPromptSetType",
        "UiPromptSetUrgentPulsingEnabled",
        "UiPromptSetVisible",
        "UiPromptWasBeatModePressedInTimeWindow",
        "UiStateMachineCanRequestTransition",
        "UiStateMachineCreate",
        "UiStateMachineDestroy",
        "UiStateMachineExists",
        "UiStateMachineIsExited",
        "UiStateMachineRequestExit",
        "UiStateMachineRequestTransition",
        "UilogAddEntryHash",
        "UilogAddOrUpdateObjective",
        "UilogAddTotalTakeEntry",
        "UilogClearCachedObjective",
        "UilogClearHasDisplayedCachedObjective",
        "UilogGetCachedObjective",
        "UilogHasDisplayedCachedObjective",
        "UilogIsEntryRegistered",
        "UilogMarkEntryAvailability",
        "UilogMarkMissionCompleted",
        "UilogRemoveEntry",
        "UilogSetCachedObjective",
        "UilogSetDisplayCompletionRating",
        "UilogSetEntryBriefTexture",
        "UilogSetEntryIconTexture",
        "UilogSetEntryPinned",
        "UilogSetHasDisplayedCachedObjective",
        "UilogSetPendingDetailsId",
        "UilogSetTotalTakeSummary",
        "UilogUpdateEntrySubheader",
        "UnloadCameraDataDict",
        "UnlockIsUnlocked",
        "UnpinInterior",
        "UnregisterInteractionLockonPrompt",
        "UpdateOnscreenKeyboard",
        "UpdatePedVariation",
        "UpdateShopItemWearableState",
        "VarString",
        "VirtualCollectionExists",
        "VirtualCollectionItemAdd",
        "VirtualCollectionReset",
        "VirtualCollectionSetInterestIndex",
        "VirtualCollectionSetSize",
    },
}

-- Every resource that loads @native-shop/client/api.lua gets the NativeShop
-- global, one that loads @native-hud/client/api.lua NativeHud, each one that loads
-- @native-lib/client/init.lua the NativeLib global.
globals = { "NativeShop", "NativeHud", "NativeLib" }

-- Game-side scripts have no os library: time them with natives such as
-- GetNetworkTimeAccurate.
for _, path in ipairs({ "**/client", "**/shared", "**/config.lua" }) do
    files[path] = { not_globals = { "os" } }
end

-- The HUD's files share one environment; each defines one module table, and the
-- library is one global.
files["resources/native-hud/client"] = {
    read_globals = { "NativeLib", "DatabindingAddDataStringFromPath" },
}

-- The bait counter is one handle, so its methods don't need self
files["resources/native-hud/client/api.lua"] = { self = false }

files["**/example-hud/client"] = { read_globals = { "NativeLib" } }

-- The business boards' and trader menu's files share one environment; each defines
-- one module table, and the library is one global. Resources that load its api.lua
-- get NativeBusiness.
files["resources/native-business"] = { globals = { "NativeBusiness" } }

files["resources/native-business/client"] = {
    globals = {
        "Bridge",
        "Businesses",
        "Flavors",
        "Render",
        "State",
        "StewQualities",
        "TraderMenu",
        -- The hook native-lib calls when any resource turns the suite's UIs off (the
        -- trader menu)
        NativeLib = {
            fields = { Interrupts = { fields = { "OnDisable" }, other_fields = true } },
            other_fields = true,
        },
    },
    read_globals = { "DisableHudContext", "EnableHudContext", "LaunchUiappByHash" },
}

files["**/example-gamertags"] = {
    read_globals = { "MumbleIsPlayerTalking" },
}

files["**/example-business"] = {
    globals = { "NativeBusiness" },
    read_globals = {
        "DatabindingAddDataBool",
        "DatabindingAddDataContainerFromPath",
        "DatabindingAddDataInt",
        "DatabindingGetDataContainerFromPath",
        "RequestStreamedTextureDict",
    },
}

-- Server scripts run with the server's natives.
files["**/example-admin-menu/server"] = {
    read_globals = {
        "DropPlayer",
        "ExecuteCommand",
        "GetNumResources",
        "GetPlayerIdentifiers",
        "GetPlayerPing",
        "GetPlayers",
        "GetResourceByFindIndex",
        "GetResourceMetadata",
        "GlobalState",
        "IsPlayerAceAllowed",
        "Player",
        "StartResource",
        "StopResource",
        "TriggerClientEvent",
    },
}

files["resources/native-shop/server"] = {
    read_globals = {
        "IsPlayerAceAllowed",
        "TriggerClientEvent",
    },
}

files["**/base-demos/server"] = {
    read_globals = {
        "GetPlayers",
    },
}

files["**/example-world-states/server"] = {
    read_globals = {
        "IsPlayerAceAllowed",
        "TriggerClientEvent",
    },
}

-- The library: everything lands in NativeLib, and its loader runs each module file
-- with load. Natives only the library calls are listed here
files["resources/native-lib"] = {
    globals = { "NativeLib" },
    read_globals = {
        "GetResourceMetadata",
    },
}

files["resources/native-lib/client"] = {
    read_globals = {
        "CanLaunchUiappByHash",
        "CloseUiappByHashImmediate",
        "IsUiappActiveByHash",
        "IsUiappRunningByHash",
        "LaunchUiappByHash",
    },
}

files["resources/native-lib/server"] = {
    read_globals = {
        "GetPlayerIdentifierByType",
        "GetPlayerName",
        "IsPlayerAceAllowed",
        "TriggerClientEvent",
    },
}

-- native-emotes' files share one environment, on native-lib; each defines one
-- module table, and the wheel sets native-lib's Interrupts.OnDisable.
files["resources/native-emotes/client"] = {
    globals = {
        "Bridge",
        "Categories",
        "Checks",
        "Emotes",
        "Slots",
        "Wheel",
        NativeLib = {
            other_fields = true,
            fields = {
                Interrupts = {
                    other_fields = true,
                    fields = { OnDisable = { read_only = false } },
                },
            },
        },
    },
}

-- Every resource that loads @native-emotes/client/api.lua gets the NativeEmotes
-- global.
files["resources/native-emotes/client/api.lua"] = {
    globals = { "NativeEmotes" },
    self = false,
}

-- example-emotes plays, answers and spins on its own: each file defines one table.
files["**/example-emotes"] = {
    globals = { "NativeEmotes", "ExampleEmotes" },
}

-- native-abilities: a client-side resource whose files each define one module
-- table, on the library's NativeLib; resources that load its api.lua files get
-- NativeAbilities.
files["resources/native-abilities"] = {
    globals = { "NativeAbilities" },
}

files["resources/native-abilities/client"] = {
    read_globals = {
        "DatabindingReadDataHashStringFromParent",
        "DatabindingReadDataIntFromParent",
    },
}

files["resources/native-abilities/server"] = {
    read_globals = { "TriggerClientEvent" },
}

files["**/example-abilities"] = {
    globals = { "NativeAbilities", "ExampleAbilities" },
}

files["**/example-abilities/server"] = {
    read_globals = { "GetPlayerName", "GetPlayerIdentifierByType", "TriggerClientEvent" },
}

-- native-rewards: one environment, each file defines one module table, all on the
-- library's NativeLib; resources that load its api.lua files get NativeRewards.
files["resources/native-rewards"] = {
    globals = {
        "NativeRewards",
        -- The hook native-lib calls when any resource turns the suite's UIs off
        NativeLib = {
            fields = { Interrupts = { fields = { "OnDisable" }, other_fields = true } },
            other_fields = true,
        },
    },
}

-- The pass and the tile are one handle each, so their methods don't need self
files["resources/native-rewards/client/api.lua"] = {
    self = false,
}

files["resources/native-rewards/server"] = {
    read_globals = { "TriggerClientEvent" },
}

files["**/example-rewards"] = {
    globals = { "NativeRewards", "ExampleRewards" },
}

files["**/example-rewards/server"] = {
    read_globals = { "GetPlayerName", "GetPlayerIdentifierByType", "TriggerClientEvent" },
}

-- native-roles: one environment per side, each file defines one module table, all
-- on the library's NativeLib; resources that load its api.lua files get
-- NativeRoles.
files["resources/native-roles"] = {
    globals = {
        "NativeRoles",
        -- The hook native-lib calls when any resource turns the suite's UIs off
        NativeLib = {
            fields = { Interrupts = { fields = { "OnDisable" }, other_fields = true } },
            other_fields = true,
        },
    },
}

files["resources/native-roles/server"] = {
    read_globals = { "TriggerClientEvent" },
}

files["**/example-roles"] = {
    globals = { "NativeRoles", "ExampleRoles" },
}

files["**/example-roles/client"] = {
    read_globals = { "GetNumberOfThreadsRunningTheScriptWithThisHash", "IsUiappRunningByHash" },
}

files["**/example-roles/server"] = {
    read_globals = { "GetPlayerName", "GetPlayerIdentifierByType", "TriggerClientEvent" },
}

-- native-catalog: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeCatalog.
files["resources/native-catalog"] = {
    globals = { "NativeCatalog" },
}

files["resources/native-catalog/client"] = {
    read_globals = { "NativeTranslate" },
}

files["**/example-catalog"] = {
    globals = { "NativeCatalog" },
}

-- native-satchel: one client environment, each file defines one module table;
-- resources that load its api.lua files get NativeSatchel.
files["resources/native-satchel"] = {
    globals = {
        "NativeSatchel",
        -- The hook native-lib calls when any resource turns the suite's UIs off
        NativeLib = {
            fields = { Interrupts = { fields = { "OnDisable" }, other_fields = true } },
            other_fields = true,
        },
    },
}

files["resources/native-satchel/client"] = {
    read_globals = {
        "DatabindingGetDataContainerFromChildIndex",
        "DatabindingGetDataContainerFromPath",
        "DatabindingSetTemplatedUiItemHashAlias",
        "DatabindingSetTemplatedUiItemListSize",
        "DisableControlAction",
        "DisableHudContext",
        "EnableHudContext",
        "InventoryIsInventoryItemFlagEnabled",
        "IsControlPressed",
        "ItemdatabaseIsKeyValid",
        "ItemdatabaseIsOverpoweredItem",
        "StartItemPreview",
        "StopItemPreview",
        "TextBlockIsLoaded",
        "TextBlockRequest",
    },
}

files["resources/native-satchel/server"] = {
    read_globals = { "TriggerClientEvent" },
}

files["**/example-satchel"] = {
    globals = { "NativeSatchel" },
}

-- native-crafting: one client environment, each file defines one module table;
-- resources that load its api.lua files get NativeCrafting.
files["resources/native-crafting"] = {
    globals = {
        "NativeCrafting",
        -- The hook native-lib calls when any resource turns the suite's UIs off
        NativeLib = {
            fields = { Interrupts = { fields = { "OnDisable" }, other_fields = true } },
            other_fields = true,
        },
    },
}

files["resources/native-crafting/client"] = {
    read_globals = {
        "DatabindingReadDataIntFromParent",
        "DisableControlAction",
        "StartItemPreview",
        "StopItemPreview",
    },
}

files["resources/native-crafting/client/api.lua"] = { globals = { "NativeCrafting" }, self = false }

files["resources/native-crafting/server"] = {
    read_globals = { "TriggerClientEvent" },
}

files["**/example-crafting"] = {
    globals = { "NativeCrafting" },
}

-- native-honor: one client environment, each file defines one module table;
-- resources that load its api.lua files get NativeHonor.
files["resources/native-honor"] = {
    globals = { "NativeHonor" },
}

files["resources/native-honor/server"] = {
    read_globals = { "TriggerClientEvent" },
}

files["**/example-honor"] = {
    globals = { "NativeHonor" },
    read_globals = { "DatabindingGetDataContainerFromPath" },
}

-- native-rank: one environment per side, each file defines one module table, all
-- on the library's NativeLib; resources that load its api.lua files get
-- NativeRank.
files["resources/native-rank"] = {
    globals = { "NativeRank" },
}

files["resources/native-rank/server"] = {
    read_globals = { "GetPlayerName", "TriggerClientEvent" },
}

files["**/example-rank"] = {
    globals = { "NativeRank" },
    read_globals = { "DatabindingGetDataContainerFromPath" },
}

-- native-hub: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeHub.
files["resources/native-hub/client/api.lua"] = {
    globals = { "NativeHub" },
    self = false,
}

files["**/example-hub"] = {
    read_globals = { "NativeHub" },
}

-- native-shelf: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeShelf.
files["resources/native-shelf/client/api.lua"] = {
    globals = { "NativeShelf" },
    self = false,
}

files["**/example-shelf"] = {
    read_globals = { "NativeShelf" },
}

-- native-tithing: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeTithing.
files["resources/native-tithing/client"] = {
    read_globals = { "DisableHudContext", "EnableHudContext" },
}

files["resources/native-tithing/client/api.lua"] = {
    globals = { "NativeTithing" },
}

files["**/example-tithing"] = {
    read_globals = { "NativeTithing" },
}

-- native-translate: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeTranslate (the catalog's Read among
-- them).
files["resources/native-translate/client"] = {
    read_globals = { "EnableHudContextThisFrame", "LaunchUiappByHashWithEntry" },
}

files["resources/native-translate/client/api.lua"] = {
    globals = { "NativeTranslate" },
}

files["**/example-translate"] = {
    read_globals = { "NativeTranslate" },
}

-- native-objectives: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeObjectives.
files["resources/native-objectives"] = {
    globals = { "NativeObjectives" },
}

files["resources/native-objectives/client"] = {
    read_globals = { "NativeLib" },
}

files["**/example-objectives"] = {
    globals = { "NativeObjectives" },
    read_globals = { "NativeLib" },
}

-- native-location: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeLocation.
files["resources/native-location"] = {
    globals = { "NativeLocation" },
}

files["resources/native-location/client/api.lua"] = { globals = { "NativeLocation" }, self = false }

files["**/example-location"] = {
    globals = { "NativeLocation" },
    read_globals = {
        "AddBoxVolumeToVolumeAggregate",
        "AddCylinderVolumeToVolumeAggregate",
        "GetClockHours",
        "GetClockMinutes",
        "GetTemperatureAtCoords",
        "GetWantedLevelThreshold",
        "IsScreenFadingIn",
        "IsScreenFadingOut",
        "NativeLib",
    },
}

-- native-wanted: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeWanted.
files["resources/native-wanted"] = {
    globals = { "NativeWanted" },
}

files["resources/native-wanted/client/api.lua"] = { globals = { "NativeWanted" }, self = false }

files["**/example-wanted"] = {
    globals = { "NativeWanted" },
    read_globals = { "NativeLib", "PlaySoundFrontend" },
}

-- native-huntmap: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeHuntMap.
files["resources/native-huntmap"] = {
    globals = { "NativeHuntMap" },
}

files["resources/native-huntmap/client/api.lua"] = { globals = { "NativeHuntMap" }, self = false }

files["**/example-huntmap"] = {
    globals = { "NativeHuntMap" },
    read_globals = { "NativeLib" },
}

-- native-documents: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeDocuments.
files["resources/native-documents"] = {
    globals = { "NativeDocuments" },
    read_globals = { "SetCustomTexturesOnObject" },
}

files["resources/native-documents/client/api.lua"] = {
    globals = { "NativeDocuments" },
    self = false,
}

files["**/example-documents"] = {
    globals = { "NativeDocuments" },
    read_globals = { "NativeTranslate" },
}

-- native-ledger: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeLedger.
files["resources/native-ledger"] = {
    globals = { "NativeLedger" },
    read_globals = { "PlaySoundFrontend" },
}

files["resources/native-ledger/client/api.lua"] = { globals = { "NativeLedger" }, self = false }

files["**/example-ledger"] = {
    globals = { "NativeLedger" },
    read_globals = { "NativeLib", "PlaySoundFrontend" },
}

-- native-minigames: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeMinigames.
files["resources/native-minigames"] = {
    globals = { "NativeMinigames" },
}

files["resources/native-minigames/client/api.lua"] = {
    globals = { "NativeMinigames" },
    self = false,
}

files["**/example-minigames"] = {
    globals = { "NativeMinigames" },
    read_globals = { "NativeLib", "PlaySoundFrontend", "UiPromptHasStandardModeCompleted" },
}

-- native-bounties: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeBounties.
files["resources/native-bounties"] = {
    globals = { "NativeBounties" },
}

files["resources/native-bounties/client"] = {
    read_globals = { "DisableEntitymask", "EnableEntitymask" },
}

files["resources/native-bounties/client/api.lua"] = { globals = { "NativeBounties" }, self = false }

files["**/example-bounties"] = {
    globals = { "NativeBounties" },
    read_globals = { "GetClosestObjectOfType", "NativeLib", "NativeTranslate", "RequestImap" },
}

-- native-missioninfo: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeMissionInfo.
files["resources/native-missioninfo"] = {
    globals = { "NativeMissionInfo" },
}

files["resources/native-missioninfo/client/api.lua"] = {
    globals = { "NativeMissionInfo" },
    self = false,
}

files["**/example-missioninfo"] = {
    globals = { "NativeMissionInfo" },
    read_globals = { "NativeLib", "PlaySoundFrontend" },
}

-- native-playermenu: one client environment, each file defines one module table;
-- resources that load its api.lua get NativePlayerMenu.
files["resources/native-playermenu"] = {
    globals = { "NativePlayerMenu" },
    read_globals = { "DatabindingAddDataBoolFromPath" },
}

files["resources/native-playermenu/client/api.lua"] = {
    globals = { "NativePlayerMenu" },
    self = false,
}

files["**/example-playermenu"] = {
    globals = { "NativePlayerMenu" },
    read_globals = { "NativeLib" },
}

-- native-inspect: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeInspect.
files["resources/native-inspect"] = {
    globals = { "NativeInspect" },
}

files["resources/native-inspect/client/api.lua"] = { globals = { "NativeInspect" }, self = false }

files["**/example-inspect"] = {
    globals = { "NativeInspect" },
    read_globals = {
        "GetCurrentPedWeaponEntityIndex",
        "GetWeaponDegradation",
        "GetWeaponPermanentDegradation",
        "NativeLib",
    },
}

-- native-fishing: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeFishing.
files["resources/native-fishing"] = {
    globals = { "NativeFishing" },
}

files["resources/native-fishing/client/api.lua"] = { globals = { "NativeFishing" }, self = false }

files["**/example-fishing"] = {
    globals = { "NativeFishing" },
    read_globals = { "NativeLib" },
}

-- native-camera: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeCamera.
files["resources/native-camera"] = {
    globals = { "NativeCamera" },
}

files["resources/native-camera/client/api.lua"] = { globals = { "NativeCamera" }, self = false }

files["**/example-camera"] = {
    globals = { "NativeCamera" },
    read_globals = { "NativeLib" },
}

-- native-death: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeDeath.
files["resources/native-death"] = {
    globals = { "NativeDeath" },
}

files["resources/native-death/client/api.lua"] = { globals = { "NativeDeath" }, self = false }

files["**/example-death"] = {
    globals = { "NativeDeath" },
    read_globals = {
        "GetIsAnimal",
        "GetPedCauseOfDeath",
        "GetPedLastDamageBone",
        "GetPedSourceOfDeath",
        "NativeLib",
        "NetworkGetPlayerIndexFromPed",
    },
}

-- native-playstyle: one client environment, each file defines one module table;
-- resources that load its api.lua get NativePlaystyle.
files["resources/native-playstyle"] = {
    globals = { "NativePlaystyle" },
}

files["resources/native-playstyle/client/api.lua"] = {
    globals = { "NativePlaystyle" },
    self = false,
}

files["**/example-playstyle"] = {
    globals = { "NativePlaystyle" },
}

files["**/example-playstyle/client"] = {
    globals = { "ExamplePlaystyle" },
    read_globals = { "NativeLib", "NetworkSetPlayerIsPassive" },
}

files["**/example-playstyle/server"] = {
    read_globals = { "GetPlayerName", "GetPlayers", "Player", "TriggerClientEvent" },
}

-- native-quickselect: one client environment, each file defines one module table;
-- resources that load its api.lua files get NativeQuickSelect.
files["resources/native-quickselect"] = {
    globals = {
        "NativeQuickSelect",
        -- The hook native-lib calls when any resource turns the suite's UIs off
        NativeLib = {
            fields = { Interrupts = { fields = { "OnDisable" }, other_fields = true } },
            other_fields = true,
        },
    },
}

files["resources/native-quickselect/client"] = {
    read_globals = {
        "GetAttributeBaseRank",
        "GetAttributeBonusRank",
        "GetAttributeRank",
        "InventoryGetInventoryItemCountWithItemid",
        "InventoryRemoveInventoryItemWithItemid",
        "StopItemPreview",
    },
}

files["**/example-quickselect"] = {
    globals = { "NativeQuickSelect" },
}

-- native-map: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeMap.
files["resources/native-map"] = {
    globals = {
        "NativeMap",
        -- The hook native-lib calls when any resource turns the suite's UIs off
        NativeLib = {
            fields = { Interrupts = { fields = { "OnDisable" }, other_fields = true } },
            other_fields = true,
        },
    },
}

files["resources/native-map/client"] = {
    read_globals = { "DoesBlipExist" },
}

files["**/example-map"] = {
    globals = { "NativeMap" },
    read_globals = { "SetBlipSprite" },
}

-- native-fasttravel: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeFastTravel.
files["resources/native-fasttravel"] = {
    globals = {
        "NativeFastTravel",
        -- The hook native-lib calls when any resource turns the suite's UIs off
        NativeLib = {
            fields = { Interrupts = { fields = { "OnDisable" }, other_fields = true } },
            other_fields = true,
        },
    },
}

files["**/example-fasttravel"] = {
    globals = { "NativeFastTravel" },
    read_globals = { "CanLaunchUiappByHash", "LaunchUiappByHash" },
}

-- native-locker: one environment per side, each file defines one module table;
-- resources that load its api.lua files get NativeLocker.
files["resources/native-locker"] = {
    globals = {
        "NativeLocker",
        -- The hook native-lib calls when any resource turns the suite's UIs off
        NativeLib = {
            fields = { Interrupts = { fields = { "OnDisable" }, other_fields = true } },
            other_fields = true,
        },
    },
}

files["resources/native-locker/server"] = {
    read_globals = { "TriggerClientEvent" },
}

files["**/example-locker"] = {
    globals = { "NativeLocker" },
}

files["**/example-locker/server"] = {
    read_globals = { "TriggerClientEvent" },
}

-- native-lobby: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeLobby.
files["resources/native-lobby"] = {
    globals = { "NativeLobby" },
}

files["resources/native-lobby/client/api.lua"] = { globals = { "NativeLobby" }, self = false }

files["**/example-lobby"] = {
    globals = { "NativeLobby" },
}

-- The tools and the offline tests run on plain Lua 5.4; they add CfxLua's
-- string.blob themselves.
files["tools"] = {
    std = "lua54",
    globals = { string = { fields = { "blob" } } },
}

-- The load guard runs in every resource right after its last include, where
-- the included resources' globals are nil when the include failed.
files["tools/guard"] = {
    std = "lua54+cfx",
    globals = { "NativeLib" },
}

-- The all-in-one bundle's loader and API loader run in RedM, on both sides. The
-- API loader runs in other resources and makes no global of its own.
files["tools/bundle"] = {
    std = "lua54+cfx",
    read_globals = {
        "GetNumResourceMetadata",
        "GetResourceMetadata",
    },
}

-- native-leaderboard: one client environment, each file defines one module table;
-- resources that load its api.lua get NativeLeaderboard.
files["resources/native-leaderboard"] = {
    globals = {
        "NativeLeaderboard",
        -- The hook native-lib calls when any resource turns the suite's UIs off
        NativeLib = {
            fields = { Interrupts = { fields = { "OnDisable" }, other_fields = true } },
            other_fields = true,
        },
    },
}

files["**/example-leaderboard"] = {
    globals = { "NativeLeaderboard" },
}

-- native-stats: one client environment, each file defines one module table;
-- resources that load its api.lua files get NativeStats.
files["resources/native-stats"] = {
    globals = {
        "NativeStats",
        -- The hook native-lib calls when any resource turns the suite's UIs off
        NativeLib = {
            fields = { Interrupts = { fields = { "OnDisable" }, other_fields = true } },
            other_fields = true,
        },
    },
}

files["resources/native-stats/client"] = {
    read_globals = {
        "DatabindingAddDataBoolFromPath",
        "DatabindingAddDataStringFromPath",
        "GetAttributeBaseRank",
        "GetAttributeBonusRank",
        "GetAttributeCoreValue",
        "GetAttributePoints",
        "GetAttributeRank",
        "GetLastMount",
        "GetMaxAttributePoints",
        "GetMaxAttributeRank",
        "GetMountOwnedByPlayer",
    },
}

files["resources/native-stats/server"] = {
    read_globals = { "TriggerClientEvent" },
}

files["**/example-stats"] = {
    globals = { "NativeStats" },
    read_globals = {
        "DatabindingGetDataContainerFromPath",
        "GetAttributeRank",
        "GetTemperatureAtCoords",
        "IsPedJumping",
        "NativeLib",
    },
}

-- Each resource's one global: its namespace table, which its namespace.lua makes
-- and its name, config and modules hang off.
local NAMESPACES = {
    ["**/base-demos"] = "BaseDemos",
    ["**/example-abilities"] = "ExampleAbilities",
    ["**/example-admin-menu"] = "ExampleAdminMenu",
    ["**/example-business"] = "ExampleBusiness",
    ["**/example-catalog"] = "ExampleCatalog",
    ["**/example-crafting"] = "ExampleCrafting",
    ["**/example-emotes"] = "ExampleEmotes",
    ["**/example-fasttravel"] = "ExampleFasttravel",
    ["**/example-general-store"] = "ExampleGeneralStore",
    ["**/example-gunsmith"] = "ExampleGunsmith",
    ["**/example-honor"] = "ExampleHonor",
    ["**/example-hub"] = "ExampleHub",
    ["**/example-hud"] = "ExampleHud",
    ["**/example-leaderboard"] = "ExampleLeaderboard",
    ["**/example-lobby"] = "ExampleLobby",
    ["**/example-location"] = "ExampleLocation",
    ["**/example-feed"] = "ExampleFeed",
    ["**/example-gamertags"] = "ExampleGamerTags",
    ["**/example-prompts"] = "ExamplePrompts",
    ["**/example-wanted"] = "ExampleWanted",
    ["**/example-huntmap"] = "ExampleHuntMap",
    ["**/example-ledger"] = "ExampleLedger",
    ["**/example-documents"] = "ExampleDocuments",
    ["**/example-minigames"] = "ExampleMinigames",
    ["**/example-bounties"] = "ExampleBounties",
    ["**/example-missioninfo"] = "ExampleMissioninfo",
    ["**/example-playermenu"] = "ExamplePlayermenu",
    ["**/example-inspect"] = "ExampleInspect",
    ["**/example-fishing"] = "ExampleFishing",
    ["**/example-camera"] = "ExampleCamera",
    ["**/example-death"] = "ExampleDeath",
    ["**/example-map"] = "ExampleMap",
    ["**/example-moonshiner"] = "ExampleMoonshiner",
    ["**/example-objectives"] = "ExampleObjectives",
    ["**/example-playstyle"] = "ExamplePlaystyle",
    ["**/example-quickselect"] = "ExampleQuickselect",
    ["**/example-rank"] = "ExampleRank",
    ["**/example-rewards"] = "ExampleRewards",
    ["**/example-roles"] = "ExampleRoles",
    ["**/example-satchel"] = "ExampleSatchel",
    ["**/example-shelf"] = "ExampleShelf",
    ["**/example-stables"] = "ExampleStables",
    ["**/example-stats"] = "ExampleStats",
    ["**/example-tailor"] = "ExampleTailor",
    ["**/example-tithing"] = "ExampleTithing",
    ["**/example-train-station"] = "ExampleTrainStation",
    ["**/example-translate"] = "ExampleTranslate",
    ["**/example-locker"] = "ExampleLocker",
    ["**/example-world-states"] = "ExampleWorldStates",
    ["resources/native-abilities"] = "NativeAbilities",
    ["resources/native-business"] = "NativeBusiness",
    ["resources/native-catalog"] = "NativeCatalog",
    ["resources/native-crafting"] = "NativeCrafting",
    ["resources/native-emotes"] = "NativeEmotes",
    ["resources/native-fasttravel"] = "NativeFastTravel",
    ["resources/native-honor"] = "NativeHonor",
    ["resources/native-hub"] = "NativeHub",
    ["resources/native-shelf"] = "NativeShelf",
    ["resources/native-hud"] = "NativeHud",
    ["resources/native-leaderboard"] = "NativeLeaderboard",
    ["resources/native-lobby"] = "NativeLobby",
    ["resources/native-location"] = "NativeLocation",
    ["resources/native-wanted"] = "NativeWanted",
    ["resources/native-huntmap"] = "NativeHuntMap",
    ["resources/native-ledger"] = "NativeLedger",
    ["resources/native-documents"] = "NativeDocuments",
    ["resources/native-minigames"] = "NativeMinigames",
    ["resources/native-bounties"] = "NativeBounties",
    ["resources/native-missioninfo"] = "NativeMissionInfo",
    ["resources/native-playermenu"] = "NativePlayerMenu",
    ["resources/native-inspect"] = "NativeInspect",
    ["resources/native-fishing"] = "NativeFishing",
    ["resources/native-camera"] = "NativeCamera",
    ["resources/native-death"] = "NativeDeath",
    ["resources/native-map"] = "NativeMap",
    ["resources/native-objectives"] = "NativeObjectives",
    ["resources/native-playstyle"] = "NativePlaystyle",
    ["resources/native-quickselect"] = "NativeQuickSelect",
    ["resources/native-rank"] = "NativeRank",
    ["resources/native-rewards"] = "NativeRewards",
    ["resources/native-roles"] = "NativeRoles",
    ["resources/native-satchel"] = "NativeSatchel",
    ["resources/native-shop"] = "NativeShop",
    ["resources/native-stats"] = "NativeStats",
    ["resources/native-tithing"] = "NativeTithing",
    ["resources/native-translate"] = "NativeTranslate",
    ["resources/native-locker"] = "NativeLocker",
}

for folder, namespace in pairs(NAMESPACES) do
    local globals = files[folder].globals or {}
    globals[#globals + 1] = namespace
    files[folder].globals = globals
end

-- The tests run as plain Lua 5.4. luaunit finds its test classes (Test*) as
-- globals, so a test file may define them at its top level.
files["tests"] = {
    std = "lua54",
    allow_defined_top = true,
}

-- The mock of RedM adds CfxLua's string.blob itself.
files["tests/mocks"] = {
    globals = { string = { fields = { "blob" } } },
}
