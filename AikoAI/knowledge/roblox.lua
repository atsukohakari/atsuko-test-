local Knowledge = {}
Knowledge.__index = Knowledge

function Knowledge.new()
	return setmetatable({
		api_database = {},
		service_database = {},
		class_database = {},
		enum_database = {},
		pattern_database = {},
		best_practices = {},
		security_patterns = {},
		performance_patterns = {},
		version = "2024.12",
		loaded = false,
	}, Knowledge)
end

function Knowledge:init(aiko)
	self.aiko = aiko
	self:load_core_database()
	self:load_services()
	self:load_classes()
	self:load_enums()
	self:load_patterns()
	self:load_best_practices()
	self:load_security_patterns()
	self:load_performance_patterns()
	self.loaded = true
end

function Knowledge:load_core_database()
	self.api_database = {
		GlobalFunctions = {
			"task.wait", "task.spawn", "task.delay", "task.defer", "task.cancel",
			"coroutine.create", "coroutine.resume", "coroutine.yield", "coroutine.wrap",
			"pcall", "xpcall", "assert", "error", "warn", "print",
			"type", "typeof", "next", "pairs", "ipairs", "select", "unpack",
			"math", "string", "table", "coroutine", "bit32", "utf8", "os", "debug",
			"Vector2", "Vector3", "CFrame", "Color3", "UDim2", "UDim", "Rect",
			"Ray", "RaycastParams", "OverlapParams", "DockWidgetPluginGuiInfo",
			"NumberSequence", "NumberRange", "ColorSequence", "Font",
			"TweenInfo", "PathWaypoint", "DateTime", "TimeZone",
		},
		Libraries = {
			math = {"abs", "acos", "asin", "atan", "atan2", "ceil", "cos", "cosh", "deg", "exp", "floor", "fmod", "frexp", "ldexp", "log", "log10", "max", "min", "modf", "pow", "rad", "random", "randomseed", "sin", "sinh", "sqrt", "tan", "tanh", "pi", "huge"},
			string = {"byte", "char", "dump", "find", "format", "gmatch", "gsub", "len", "lower", "match", "pack", "packsize", "rep", "reverse", "sub", "unpack", "upper", "split", "pack", "unpack"},
			table = {"insert", "remove", "sort", "concat", "move", "pack", "unpack", "clear", "find", "freeze", "isfrozen", "clone"},
			coroutine = {"create", "resume", "yield", "wrap", "status", "running", "close"},
			bit32 = {"arshift", "band", "bnot", "bor", "bxor", "btest", "extract", "lrotate", "lshift", "replace", "rrotate", "rshift"},
			utf8 = {"char", "charpattern", "codepoint", "codes", "len", "nfd", "nfc", "nfc", "offset"},
			os = {"clock", "date", "difftime", "time"},
			debug = {"traceback", "profilebegin", "profileend", "getinfo", "getlocal", "getupvalue", "setlocal", "setupvalue", "getmetatable", "setmetatable"},
		},
	}
end

function Knowledge:load_services()
	self.service_database = {
		Players = {
			description = "Manages player connections and data",
			methods = {"GetPlayerFromCharacter", "GetPlayerByUserId", "GetPlayers", "CreateLocalPlayer", "BanAsync", "UnbanAsync"},
			properties = {"LocalPlayer", "MaxPlayers", "PreferredPlayers", "RespawnTime"},
			events = {"PlayerAdded", "PlayerRemoving", "PlayerMoved"},
			client_only = false,
			security = "PluginSecurity",
		},
		Workspace = {
			description = "Root container for 3D world objects",
			methods = {"Raycast", "Spherecast", "Blockcast", "GetPartBoundsInBox", "GetPartBoundsInRadius", "GetPartsInPart", "ArePartsTouchingOthers", "JoinToOutsiders"},
			properties = {"CurrentCamera", "Gravity", "FallenPartsDestroyHeight", "StreamingEnabled", "StreamingTargetRadius"},
			events = {"DescendantAdded", "DescendantRemoving"},
			client_only = false,
			security = "None",
		},
		RunService = {
			description = "Manages game loop and frame timing",
			methods = {"IsClient", "IsServer", "IsStudio", "Run", "Stop", "Pause"},
			properties = {},
			events = {"Heartbeat", "RenderStepped", "Stepped", "PreSimulation", "PostSimulation"},
			client_only = false,
			security = "None",
		},
		TweenService = {
			description = "Creates and manages tweens for smooth interpolation",
			methods = {"Create", "GetTweenInfo"},
			properties = {},
			events = {},
			client_only = false,
			security = "None",
		},
		UserInputService = {
			description = "Handles user input from keyboard, mouse, touch, gamepad",
			methods = {"GetGamepadState", "GetKeysPressed", "GetMouseLocation", "GetMouseDelta", "IsKeyDown", "IsMouseButtonPressed", "IsGamepadButtonDown"},
			properties = {"MouseBehavior", "MouseIconEnabled", "TouchEnabled", "KeyboardEnabled", "GamepadEnabled", "MouseEnabled"},
			events = {"InputBegan", "InputChanged", "InputEnded", "TouchStarted", "TouchMoved", "TouchEnded", "JumpRequest", "TextBoxFocused", "TextBoxFocusReleased"},
			client_only = true,
			security = "None",
		},
		ReplicatedStorage = {
			description = "Replicates data from server to all clients",
			methods = {},
			properties = {},
			events = {},
			client_only = false,
			security = "None",
		},
		ServerStorage = {
			description = "Storage accessible only from server",
			methods = {},
			properties = {},
			events = {},
			client_only = false,
			security = "ServerScriptSecurity",
		},
		StarterGui = {
			description = "GUI elements copied to PlayerGui on spawn",
			methods = {"SetCore", "GetCore", "SetCoreGuiEnabled", "GetCoreGuiEnabled"},
			properties = {},
			events = {},
			client_only = false,
			security = "None",
		},
		StarterPlayer = {
			description = "Default properties for new players",
			methods = {},
			properties = {"CharacterWalkSpeed", "CharacterJumpHeight", "LoadCharacterAppearance", "EnableMouseLockOption", "CameraMode", "CameraMaxZoomDistance", "CameraMinZoomDistance"},
			events = {},
			client_only = false,
			security = "None",
		},
		StarterPack = {
			description = "Tools given to players on spawn",
			methods = {},
			properties = {},
			events = {},
			client_only = false,
			security = "None",
		},
		Teams = {
			description = "Manages team assignments",
			methods = {"CreateTeam", "GetTeams"},
			properties = {},
			events = {"TeamAdded", "TeamRemoved"},
			client_only = false,
			security = "None",
		},
		Lighting = {
			description = "Global lighting and atmosphere settings",
			methods = {"GetMinutesAfterMidnight", "SetMinutesAfterMidnight"},
			properties = {"Ambient", "OutdoorAmbient", "Brightness", "ClockTime", "GeographicLatitude", "TimeOfDay", "FogStart", "FogEnd", "FogColor", "GlobalShadows", "ShadowSoftness", "EnvironmentDiffuseScale", "EnvironmentSpecularScale", "ExposureCompensation"},
			events = {},
			client_only = false,
			security = "None",
		},
		SoundService = {
			description = "Global audio settings and effects",
			methods = {"PlayLocalSound", "GetListener"},
			properties = {"Volume", "DistanceFactor", "DopplerScale", "RollOffMode", "RespectFilteringEnabled"},
			events = {},
			client_only = false,
			security = "None",
		},
		Chat = {
			description = "Chat system management",
			methods = {"Chat", "FilterStringAsync", "FilterStringForBroadcastAsync", "RegisterChatCallback", "UnregisterChatCallback"},
			properties = {},
			events = {},
			client_only = false,
			security = "None",
		},
		TextService = {
			description = "Text filtering and measurement",
			methods = {"FilterStringAsync", "GetTextSize", "GetTextBoundsAsync"},
			properties = {},
			events = {},
			client_only = false,
			security = "None",
		},
		HttpService = {
			description = "HTTP requests and JSON handling",
			methods = {"GetAsync", "PostAsync", "RequestAsync", "JSONEncode", "JSONDecode", "UrlEncode", "GenerateGUID"},
			properties = {"HttpEnabled"},
			events = {},
			client_only = false,
			security = "None",
		},
		DataStoreService = {
			description = "Persistent data storage",
			methods = {"GetDataStore", "GetOrderedDataStore", "GetGlobalDataStore", "ListDataStoresAsync", "ListKeysAsync"},
			properties = {},
			events = {},
			client_only = false,
			security = "None",
		},
		MessagingService = {
			description = "Cross-server communication",
			methods = {"PublishAsync", "SubscribeAsync"},
			properties = {},
			events = {},
			client_only = false,
			security = "None",
		},
		TeleportService = {
			description = "Teleport players between places",
			methods = {"TeleportAsync", "TeleportToPrivateServer", "GetLocalPlayerTeleportData", "SetTeleportGui", "GetTeleportSetting"},
			properties = {},
			events = {"TeleportInitFailed", "LocalPlayerArrivedFromTeleport"},
			client_only = false,
			security = "None",
		},
		MarketplaceService = {
			description = "Game passes, developer products, assets",
			methods = {"UserOwnsGamePassAsync", "PromptGamePassPurchase", "PromptProductPurchase", "GetProductInfo", "SignalPromptGamePassPurchaseFinished", "SignalPromptProductPurchaseFinished"},
			properties = {},
			events = {"PromptGamePassPurchaseFinished", "PromptProductPurchaseFinished"},
			client_only = false,
			security = "None",
		},
		BadgeService = {
			description = "Award and check badges",
			methods = {"AwardBadge", "UserHasBadgeAsync", "GetBadgeInfoAsync"},
			properties = {},
			events = {},
			client_only = false,
			security = "None",
		},
		PathfindingService = {
			description = "Navigation mesh and pathfinding",
			methods = {"CreatePath", "FindPathAsync"},
			properties = {},
			events = {},
			client_only = false,
			security = "None",
		},
		PhysicsService = {
			description = "Collision groups and physics settings",
			methods = {"CreateCollisionGroup", "RemoveCollisionGroup", "RenameCollisionGroup", "SetCollisionGroup", "GetCollisionGroupId", "CollisionGroupsAreCollidable", "SetCollisionGroupsCollidable", "RegisterCollisionGroup", "UnregisterCollisionGroup"},
			properties = {},
			events = {},
			client_only = false,
			security = "None",
		},
		LocalizationService = {
			description = "Localization and translation",
			methods = {"GetTranslatorForPlayerAsync", "GetTranslatorForLocaleAsync"},
			properties = {"RobloxLocaleId", "SystemLocaleId"},
			events = {},
			client_only = false,
			security = "None",
		},
		GuiService = {
			description = "GUI navigation and settings",
			methods = {"SetInspectMenuEnabled", "IsTenFootInterface", "AddSelectionParent", "RemoveSelectionParent", "GetSelectedObject", "Select", "SetMenuIsOpen"},
			properties = {"PreferredTransparency", "ReducedMotionEnabled", "ScreenInsets"},
			events = {"MenuOpened", "MenuClosed", "ErrorMessageChanged"},
			client_only = true,
			security = "None",
		},
		ContextActionService = {
			description = "Contextual input bindings",
			methods = {"BindAction", "UnbindAction", "BindActionAtPriority", "GetAllBoundActionInfo", "GetButton", "SetPosition", "SetTitle", "SetImage"},
			properties = {},
			events = {},
			client_only = true,
			security = "None",
		},
		ProximityPromptService = {
			description = "Proximity prompt management",
			methods = {},
			properties = {"Enabled", "MaxActivationDistance", "ClickablePrompt", "HoldDuration", "KeyboardKeyCode", "GamepadKeyCode", "ActionText", "ObjectText", "Style"},
			events = {"PromptTriggered", "PromptButtonHoldBegan", "PromptButtonHoldEnded"},
			client_only = true,
			security = "None",
		},
		CollectionService = {
			description = "Tag-based object management",
			methods = {"AddTag", "RemoveTag", "HasTag", "GetTags", "GetTagged", "GetInstanceAddedSignal", "GetInstanceRemovedSignal"},
			properties = {},
			events = {},
			client_only = false,
			security = "None",
		},
		MaterialService = {
			description = "Custom material management",
			methods = {"CreateMaterialVariant", "GetMaterialVariants", "Use2022Materials"},
			properties = {},
			events = {},
			client_only = false,
			security = "None",
		},
		ScriptContext = {
			description = "Script execution context and error handling",
			methods = {"AddCoreScriptLocal", "SaveScriptProfilingData"},
			properties = {"ScriptsDisabled", "EnableBetaFeatures"},
			events = {"Error", "ScriptError"},
			client_only = false,
			security = "RobloxScriptSecurity",
		},
	}
end

function Knowledge:load_classes()
	self.class_database = {
		Part = {
			superclass = "BasePart",
			properties = {"Anchored", "CanCollide", "CanTouch", "CanQuery", "Massless", "Shape", "Size", "Position", "Rotation", "CFrame", "Color", "Material", "Transparency", "Reflectance", "Friction", "Elasticity", "BottomSurface", "TopSurface", "LeftSurface", "RightSurface", "FrontSurface", "BackSurface"},
			methods = {"GetMass", "GetTouchingParts", "ApplyImpulse", "ApplyAngularImpulse", "SetNetworkOwner", "GetNetworkOwner", "GetRootPart"},
			events = {"Touched", "TouchEnded"},
		},
		MeshPart = {
			superclass = "BasePart",
			properties = {"MeshId", "TextureId", "DoubleSided", "MeshSize", "Scale", "VertexColor", "CollisionFidelity", "RenderFidelity"},
			methods = {},
			events = {},
		},
		UnionOperation = {
			superclass = "BasePart",
			properties = {"UsePartColor", "AssetId", "ChildData", "InitialSize"},
			methods = {"SubtractAsync", "UnionAsync"},
			events = {},
		},
		Script = {
			superclass = "LuaSourceContainer",
			properties = {"RunContext", "Disabled", "Source", "LinkedSource"},
			methods = {},
			events = {},
		},
		LocalScript = {
			superclass = "LuaSourceContainer",
			properties = {"RunContext", "Disabled", "Source", "LinkedSource"},
			methods = {},
			events = {},
		},
		ModuleScript = {
			superclass = "LuaSourceContainer",
			properties = {"Source", "LinkedSource"},
			methods = {},
			events = {},
		},
		RemoteEvent = {
			superclass = "Instance",
			properties = {},
			methods = {"FireServer", "FireClient", "FireAllClients", "FireClients"},
			events = {"OnServerEvent", "OnClientEvent"},
		},
		RemoteFunction = {
			superclass = "Instance",
			properties = {},
			methods = {"InvokeServer", "InvokeClient"},
			events = {"OnServerInvoke", "OnClientInvoke"},
		},
		BindableEvent = {
			superclass = "Instance",
			properties = {},
			methods = {"Fire"},
			events = {"Event"},
		},
		BindableFunction = {
			superclass = "Instance",
			properties = {},
			methods = {"Invoke"},
			events = {"OnInvoke"},
		},
		ScreenGui = {
			superclass = "LayerCollector",
			properties = {"IgnoreGuiInset", "ResetOnSpawn", "ZIndexBehavior", "DisplayOrder", "Enabled", "SafeAreaCompatibility", "ScreenInsets"},
			methods = {},
			events = {},
		},
		Frame = {
			superclass = "GuiObject",
			properties = {"BorderSizePixel", "BorderColor3", "BackgroundColor3", "BackgroundTransparency", "Size", "Position", "AnchorPoint", "ClipsDescendants", "AutomaticSize"},
			methods = {},
			events = {},
		},
		TextLabel = {
			superclass = "GuiObject",
			properties = {"Text", "TextColor3", "TextSize", "FontFace", "TextScaled", "TextWrapped", "TextXAlignment", "TextYAlignment", "RichText", "BackgroundColor3", "BackgroundTransparency", "Size", "Position"},
			methods = {},
			events = {},
		},
		TextButton = {
			superclass = "TextLabel",
			properties = {"AutoButtonColor", "Selected", "Style"},
			methods = {},
			events = {"MouseButton1Click", "MouseButton1Down", "MouseButton1Up", "MouseButton2Click", "Activated"},
		},
		TextBox = {
			superclass = "TextLabel",
			properties = {"ClearTextOnFocus", "MultiLine", "PlaceholderText", "PlaceholderColor3", "ShowNativeInput", "TextEditable", "ClearTextOnFocus"},
			methods = {"CaptureFocus", "ReleaseFocus"},
			events = {"Focused", "FocusLost", "TextChanged"},
		},
		ImageLabel = {
			superclass = "GuiObject",
			properties = {"Image", "ImageColor3", "ImageTransparency", "ScaleType", "SliceCenter", "SliceScale", "TileSize", "BackgroundColor3", "BackgroundTransparency"},
			methods = {},
			events = {},
		},
		ImageButton = {
			superclass = "ImageLabel",
			properties = {"AutoButtonColor", "Selected", "HoverImage", "PressedImage"},
			methods = {},
			events = {"MouseButton1Click", "Activated"},
		},
		ScrollingFrame = {
			superclass = "GuiObject",
			properties = {"CanvasSize", "ScrollBarImageColor3", "ScrollBarImageTransparency", "ScrollBarThickness", "ScrollingDirection", "ScrollingEnabled", "VerticalScrollBarInset", "HorizontalScrollBarInset", "AutomaticCanvasSize"},
			methods = {},
			events = {},
		},
		UIListLayout = {
			superclass = "UIBaseLayout",
			properties = {"FillDirection", "HorizontalAlignment", "VerticalAlignment", "SortOrder", "Padding", "ItemLineAlignment"},
			methods = {},
			events = {},
		},
		UIGridLayout = {
			superclass = "UIBaseLayout",
			properties = {"CellSize", "CellPadding", "FillDirection", "HorizontalAlignment", "VerticalAlignment", "SortOrder", "StartCorner", "FillDirectionMaxCells"},
			methods = {},
			events = {},
		},
		UICorner = {
			superclass = "GuiObject",
			properties = {"CornerRadius"},
			methods = {},
			events = {},
		},
		UIStroke = {
			superclass = "GuiObject",
			properties = {"Thickness", "Color", "Transparency", "LineJoinMode", "ApplyStrokeMode"},
			methods = {},
			events = {},
		},
		UIGradient = {
			superclass = "GuiObject",
			properties = {"Color", "Rotation", "Transparency", "Offset", "Enabled"},
			methods = {},
			events = {},
		},
		UIPadding = {
			superclass = "GuiObject",
			properties = {"PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight"},
			methods = {},
			events = {},
		},
		Humanoid = {
			superclass = "Instance",
			properties = {"Health", "MaxHealth", "WalkSpeed", "JumpHeight", "JumpPower", "HipHeight", "CameraOffset", "NameDisplayDistance", "NameOcclusion", "DisplayDistanceType", "AutomaticScalingEnabled", "BreakJointsOnDeath", "RequiresNeck", "RigType", "RootPart", "MoveDirection", "PlatformStand", "Sit", "Jump", "TargetPoint"},
			methods = {"TakeDamage", "Heal", "MoveTo", "ChangeState", "GetState", "AddAccessory", "RemoveAccessories", "EquipTool", "UnequipTools", "LoadAnimation", "PlayAnimation", "GetPlayingAnimationTracks"},
			events = {"Died", "HealthChanged", "StateChanged", "Running", "Jumping", "Climbing", "Swimming", "Seated", "PlatformStanding", "Ragdoll", "FallingDown", "GettingUp", "Moving", "Idle"},
		},
		Animation = {
			superclass = "Instance",
			properties = {"AnimationId", "Loop", "Priority"},
			methods = {},
			events = {},
		},
		Animator = {
			superclass = "Instance",
			properties = {},
			methods = {"LoadAnimation", "GetPlayingAnimationTracks"},
			events = {},
		},
		Tool = {
			superclass = "Instance",
			properties = {"Enabled", "Grip", "GripForward", "GripPos", "GripRight", "GripUp", "RequiresHandle", "CanBeDropped", "ManualActivationOnly", "ToolTip"},
			methods = {},
			events = {"Activated", "Deactivated", "Equipped", "Unequipped"},
		},
		DataStore = {
			superclass = "Instance",
			properties = {},
			methods = {"GetAsync", "SetAsync", "UpdateAsync", "IncrementAsync", "RemoveAsync", "GetVersionAsync", "ListVersionsAsync", "OnUpdate"},
			events = {},
		},
		OrderedDataStore = {
			superclass = "DataStore",
			properties = {},
			methods = {"GetSortedAsync", "SetAsync", "UpdateAsync", "IncrementAsync", "RemoveAsync"},
			events = {},
		},
		RaycastParams = {
			superclass = "Instance",
			properties = {"FilterDescendantsInstances", "FilterType", "IgnoreWater", "CollisionGroup", "RespectCanCollide", "RespectCanTouch", "RespectCanQuery", "BruteForceAllSlow"},
			methods = {},
			events = {},
		},
		OverlapParams = {
			superclass = "Instance",
			properties = {"FilterDescendantsInstances", "FilterType", "CollisionGroup", "RespectCanCollide", "RespectCanTouch", "RespectCanQuery", "BruteForceAllSlow", "MaxParts"},
			methods = {},
			events = {},
		},
		TweenInfo = {
			superclass = "Instance",
			properties = {"Time", "EasingStyle", "EasingDirection", "RepeatCount", "Reverses", "DelayTime"},
			methods = {},
			events = {},
		},
		Tween = {
			superclass = "Instance",
			properties = {"PlaybackState", "TweenInfo"},
			methods = {"Play", "Pause", "Cancel", "Destroy"},
			events = {"Completed", "Cancelled"},
		},
		Path = {
			superclass = "Instance",
			properties = {"Status", "Waypoints"},
			methods = {"Run", "Blockcast", "GetWaypoints", "Destroy"},
			events = {"Blocked", "Unblocked"},
		},
		ProximityPrompt = {
			superclass = "Instance",
			properties = {"ActionText", "ObjectText", "HoldDuration", "MaxActivationDistance", "KeyboardKeyCode", "GamepadKeyCode", "ClickablePrompt", "Enabled", "RequiresLineOfSight", "Exclusivity", "Style", "TriggerOffset"},
			methods = {"InputHoldBegin", "InputHoldEnd"},
			events = {"Triggered", "TriggerEnded", "PromptButtonHoldBegan", "PromptButtonHoldEnded"},
		},
		Sound = {
			superclass = "Instance",
			properties = {"SoundId", "Volume", "Pitch", "Looped", "PlayOnRemove", "PlaybackSpeed", "TimePosition", "RollOffMode", "RollOffMinDistance", "RollOffMaxDistance", "EmitterSize", "SoundGroup"},
			methods = {"Play", "Pause", "Stop", "Destroy"},
			events = {"Ended", "Paused", "Played", "Stopped", "Loaded", "TimePositionChanged"},
		},
		ParticleEmitter = {
			superclass = "Instance",
			properties = {"Texture", "Lifetime", "Rate", "Speed", "SpreadAngle", "Rotation", "RotSpeed", "Size", "Transparency", "Color", "LightEmission", "LightInfluence", "Acceleration", "Drag", "VelocitySpread", "EmissionDirection", "FlipbookLayout", "FlipbookFramerate", "FlipbookMode", "FlipbookStartRandom", "Squash", "ZOffset", "Enabled", "TimeScale", "WindAffectsDrag"},
			methods = {"Emit", "Clear"},
			events = {},
		},
		Beam = {
			superclass = "Instance",
			properties = {"Texture", "TextureMode", "TextureLength", "TextureSpeed", "Width0", "Width1", "CurveSize0", "CurveSize1", "Color", "Transparency", "LightEmission", "LightInfluence", "FaceCamera", "Segments", "Width0", "Width1", "Attachment0", "Attachment1"},
			methods = {},
			events = {},
		},
		Trail = {
			superclass = "Instance",
			properties = {"Texture", "TextureMode", "TextureLength", "MinLength", "MaxLength", "Lifetime", "WidthScale", "Color", "Transparency", "LightEmission", "LightInfluence", "FaceCamera", "Attachment0", "Attachment1", "Enabled"},
			methods = {},
			events = {},
		},
		Attachment = {
			superclass = "Instance",
			properties = {"Position", "Rotation", "Axis", "SecondaryAxis", "Visible", "WorldPosition", "WorldAxis", "WorldSecondaryAxis", "WorldCFrame"},
			methods = {},
			events = {},
		},
		Constraint = {
			superclass = "Instance",
			properties = {"Enabled", "Visible", "Active", "Restitution", "LimitsEnabled", "UpperLimit", "LowerLimit", "Stiffness", "Damping", "MaxForce", "MaxTorque", "MotorMaxForce", "MotorMaxTorque", "ServoMaxForce", "ServoMaxTorque"},
			methods = {},
			events = {},
		},
		WeldConstraint = {
			superclass = "Constraint",
			properties = {"Part0", "Part1"},
			methods = {},
			events = {},
		},
		Motor6D = {
			superclass = "Constraint",
			properties = {"Part0", "Part1", "C0", "C1", "CurrentAngle", "DesiredAngle", "MaxVelocity", "MaxForce"},
			methods = {},
			events = {},
		},
	}
end

function Knowledge:load_enums()
	self.enum_database = {
		Enum = {
			Material = {"Plastic", "Wood", "Slate", "Concrete", "CorrodedMetal", "DiamondPlate", "Foil", "Grass", "Ice", "Marble", "Granite", "Brick", "Pebble", "Sand", "Fabric", "SmoothPlastic", "Metal", "WoodPlanks", "Cobblestone", "Air", "Water", "Rock", "Glacier", "Snow", "Sandstone", "Mud", "Basalt", "Ground", "CrackedLava", "Neon", "Glass", "ForceField", "LeafyGrass", "Salt", "Limestone", "Pavement", "Asphalt", "Cobblestone", "Brick", "Rock", "Glacier", "Snow", "Sandstone", "Mud", "Basalt"},
			EasingStyle = {"Linear", "Sine", "Back", "Quad", "Quart", "Quint", "Bounce", "Elastic", "Exponential", "Circular", "Cubic"},
			EasingDirection = {"In", "Out", "InOut"},
			Font = {"Gotham", "GothamBlack", "GothamBold", "GothamMedium", "GothamSemibold", "Arial", "ArialBold", "SourceSans", "SourceSansBold", "SourceSansSemibold", "SourceSansLight", "SourceSansItalic", "Bodoni", "Garamond", "Cartoon", "Code", "Fantasy", "SciFi", "Arcade", "Highway", "Legacy", "Ubuntu", "Nunito", "Jura", "Oswald", "Michroma", "PatuaOne", "Kalam", "GrenzeGotisch", "Fondamento", "Antique", "Arcade", "Nunito", "Gotham"},
			TextXAlignment = {"Left", "Center", "Right"},
			TextYAlignment = {"Top", "Center", "Bottom"},
			ScaleType = {"Stretch", "Fit", "Crop", "Tile", "Slice"},
			FillDirection = {"Horizontal", "Vertical"},
			HorizontalAlignment = {"Left", "Center", "Right"},
			VerticalAlignment = {"Top", "Center", "Bottom"},
			SortOrder = {"LayoutOrder", "Name"},
			StartCorner = {"TopLeft", "TopRight", "BottomLeft", "BottomRight"},
			RaycastFilterType = {"Exclude", "Include"},
			CollisionFidelity = {"Default", "Box", "Hull", "PreciseConvexDecomposition"},
			RenderFidelity = {"Automatic", "Precise", "Performance"},
			HumanoidStateType = {"Running", "RunningNoPhysics", "Jumping", "FallingDown", "Flying", "Freefall", "GettingUp", "Landed", "Swimming", "Climbing", "Seated", "PlatformStanding", "Dead", "Physics", "Falling", "Ragdoll", "StrafingNoPhysics"},
			CameraMode = {"Classic", "LockFirstPerson"},
			MouseBehavior = {"Default", "LockCenter", "LockCurrentPosition"},
			InputType = {"Keyboard", "MouseButton1", "MouseButton2", "MouseButton3", "MouseWheel", "MouseMovement", "Touch", "Gamepad1", "Gamepad2", "Gamepad3", "Gamepad4", "Gamepad5", "Gamepad6", "Gamepad7", "Gamepad8", "Accelerometer", "Gyroscope", "Focus", "TextInput"},
			KeyCode = {"Unknown", "Backspace", "Tab", "Clear", "Return", "Pause", "Escape", "Space", "QuotedDouble", "Hash", "DollarSign", "Percent", "Ampersand", "Quote", "LeftParenthesis", "RightParenthesis", "Asterisk", "Plus", "Comma", "Minus", "Period", "Slash", "Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Colon", "Semicolon", "LessThan", "Equals", "GreaterThan", "Question", "At", "LeftBracket", "BackSlash", "RightBracket", "Caret", "Underscore", "Backquote", "A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z", "Delete", "LeftControl", "RightControl", "LeftAlt", "RightAlt", "LeftShift", "RightShift", "LeftMeta", "RightMeta", "LeftSuper", "RightSuper", "ModeChange", "NumLock", "ScrollLock", "KeypadZero", "KeypadOne", "KeypadTwo", "KeypadThree", "KeypadFour", "KeypadFive", "KeypadSix", "KeypadSeven", "KeypadEight", "KeypadNine", "KeypadPeriod", "KeypadDivide", "KeypadMultiply", "KeypadMinus", "KeypadPlus", "KeypadEnter", "KeypadEquals", "F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9", "F10", "F11", "F12", "PrintScreen", "Insert", "Home", "PageUp", "PageDown", "End", "Up", "Down", "Left", "Right", "W", "A", "S", "D", "Q", "E", "R", "F", "T", "G", "Y", "H", "U", "I", "O", "P"},
			UserInputState = {"Begin", "Change", "End", "Cancel"},
			TextFilterResult = {"Success", "UserNotFound", "NotAllowed", "RateLimited", "InternalError"},
			DataStoreRequestType = {"GetAsync", "SetAsync", "UpdateAsync", "IncrementAsync", "RemoveAsync", "GetSortedAsync", "ListKeysAsync", "ListDataStoresAsync", "OnUpdate"},
			HttpRequestType = {"Get", "Post", "Put", "Patch", "Delete", "Head", "Options"},
			TeleportState = {"Requested", "Failed", "InProgress", "WaitingForServer", "WaitingForClient", "Teleporting"},
			ProximityPromptStyle = {"Default", "Custom"},
			ProximityPromptExclusivity = {"AlwaysShow", "OnePerButton", "OneGlobally"},
			ZIndexBehavior = {"Global", "Sibling"},
			ScrollingDirection = {"X", "Y", "XY"},
			VerticalScrollBarInset = {"None", "Always", "ScrollBar"},
			HorizontalScrollBarInset = {"None", "Always", "ScrollBar"},
			AutomaticCanvasSize = {"None", "X", "Y", "XY"},
			LineJoinMode = {"Miter", "Round", "Bevel"},
			ApplyStrokeMode = {"Border", "Contextual"},
			CollisionGroup = {"Default"},
			BodyPartR15 = {"Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot"},
			JointType = {"Motor", "Hinge", "BallSocket", "Prismatic", "Cylindrical", "Spring", "Rope", "AlignPosition", "AlignOrientation", "Motor6D", "Weld", "NoCollision"},
			ActuatorType = {"None", "Motor", "Servo"},
			MotorDirection = {"Forward", "Reverse"},
			AnimationPriority = {"Core", "Idle", "Movement", "Action", "Action2", "Action3", "Action4"},
			WrapMode = {"Once", "Loop", "PingPong"},
			LoopMode = {"Once", "Loop", "PingPong"},
		}
	}
end

function Knowledge:load_patterns()
	self.pattern_database = {
		["Singleton"] = {
			description = "Ensure single instance across require calls",
			template = [[
local Module = {}
local instance = nil

function Module.GetInstance()
	if not instance then
		instance = Module._new()
	end
	return instance
end

function Module._new()
	local self = setmetatable({}, {__index = Module})
	-- initialization
	return self
end

return Module
]],
			use_cases = {"Managers", "Services", "Controllers", "State holders"},
			pros = {"Global access", "Lazy initialization", "Memory efficient"},
			cons = {"Global state", "Testing difficulty", "Hidden dependencies"},
		},
		["Module"] = {
			description = "Standard Luau module pattern",
			template = [[
local Module = {}

function Module.PublicMethod(param: Type): ReturnType
	-- implementation
	return result
end

local function privateHelper()
	-- internal logic
end

return Module
]],
			use_cases = {"All reusable code", "Utility libraries", "Data structures"},
			pros = {"Clean encapsulation", "Explicit exports", "Type safety"},
			cons = {"None significant"},
		},
		["Event-driven"] = {
			description = "Decoupled communication via events",
			template = [[
local Event = {}
Event.__index = Event

function Event.new()
	return setmetatable({_listeners = {}}, Event)
end

function Event:Connect(callback)
	local connection = {}
	connection.callback = callback
	connection.disconnected = false
	table.insert(self._listeners, connection)
	return connection
end

function Event:Fire(...)
	for _, conn in ipairs(self._listeners) do
		if not conn.disconnected then
			task.spawn(conn.callback, ...)
		end
	end
end

function connection:Disconnect()
	connection.disconnected = true
end

return Event
]],
			use_cases = {"UI callbacks", "Game events", "System communication", "Async operations"},
			pros = {"Decoupled", "Multiple listeners", "Async safe"},
			cons = {"Memory leaks if not disconnected", "Order not guaranteed"},
		},
		["State Machine"] = {
			description = "Finite state management",
			template = [[
local StateMachine = {}
StateMachine.__index = StateMachine

function StateMachine.new(initialState, states)
	local self = setmetatable({
		current = initialState,
		states = states,
		previous = nil,
	}, StateMachine)
	return self
end

function StateMachine:Transition(newState)
	if not self.states[newState] then return false end
	if self.current and self.states[self.current].exit then
		self.states[self.current].exit(self)
	end
	self.previous = self.current
	self.current = newState
	if self.states[newState].enter then
		self.states[newState].enter(self)
	end
	return true
end

function StateMachine:Update(dt)
	if self.states[self.current].update then
		self.states[self.current].update(self, dt)
	end
end

return StateMachine
]],
			use_cases = {"Character states", "AI behavior", "UI flows", "Game phases"},
			pros = {"Clear transitions", "Encapsulated logic", "Easy debugging"},
			cons = {"State explosion", "Transition complexity"},
		},
		["Observer"] = {
			description = "Publish-subscribe pattern",
			template = [[
local Observable = {}
Observable.__index = Observable

function Observable.new()
	return setmetatable({_observers = {}}, Observable)
end

function Observable:Subscribe(observer)
	table.insert(self._observers, observer)
	return function()
		for i, o in ipairs(self._observers) do
			if o == observer then table.remove(self._observers, i) break end
		end
	end
end

function Observable:Notify(event, data)
	for _, observer in ipairs(self._observers) do
		if observer[event] then
			task.spawn(observer[event], observer, data)
		end
	end
end

return Observable
]],
			use_cases = {"Data binding", "Reactive UI", "Event aggregation", "Cross-system communication"},
			pros = {"Loose coupling", "Dynamic subscriptions", "Reactive"},
			cons = {"Implicit flow", "Debugging difficulty"},
		},
		["Object Pool"] = {
			description = "Reuse instances to reduce GC pressure",
			template = [[
local ObjectPool = {}
ObjectPool.__index = ObjectPool

function ObjectPool.new(createFn, resetFn, initialSize)
	local self = setmetatable({
		_create = createFn,
		_reset = resetFn,
		_available = {},
		_inUse = {},
	}, ObjectPool)
	for i = 1, initialSize or 0 do
		table.insert(self._available, createFn())
	end
	return self
end

function ObjectPool:Get()
	local obj = table.remove(self._available)
	if not obj then obj = self._create() end
	self._inUse[obj] = true
	return obj
end

function ObjectPool:Return(obj)
	if self._inUse[obj] then
		self._inUse[obj] = nil
		self._reset(obj)
		table.insert(self._available, obj)
	end
end

return ObjectPool
]],
			use_cases = {"Particles", "Projectiles", "Effects", "Temporary objects", "High-frequency creation"},
			pros = {"Reduces GC", "Predictable performance", "Memory stable"},
			cons = {"Manual management", "Reset complexity", "Pool sizing"},
		},
		["Component"] = {
			description = "Composition over inheritance for game objects",
			template = [[
local Component = {}
Component.__index = Component

function Component.new(entity)
	return setmetatable({entity = entity, active = true}, Component)
end

function Component:Update(dt)
	-- override
end

function Component:Destroy()
	self.active = false
end

local Entity = {}
Entity.__index = Entity

function Entity.new()
	return setmetatable({components = {}}, Entity)
end

function Entity:AddComponent(componentType, ...)
	local comp = componentType.new(self, ...)
	self.components[componentType] = comp
	return comp
end

function Entity:GetComponent(componentType)
	return self.components[componentType]
end

function Entity:RemoveComponent(componentType)
	local comp = self.components[componentType]
	if comp then comp:Destroy() end
	self.components[componentType] = nil
end

function Entity:Update(dt)
	for _, comp in pairs(self.components) do
		if comp.active then comp:Update(dt) end
	end
end

return {Component = Component, Entity = Entity}
]],
			use_cases = {"Game entities", "Modular systems", "ECS-lite", "Flexible objects"},
			pros = {"Flexible", "Reusable", "Testable", "Composable"},
			cons = {"Indirection", "Performance overhead", "Complexity"},
		},
		["Command"] = {
			description = "Encapsulate actions as objects",
			template = [[
local Command = {}
Command.__index = Command

function Command.new(executeFn, undoFn)
	return setmetatable({execute = executeFn, undo = undoFn}, Command)
end

local CommandManager = {}
CommandManager.__index = CommandManager

function CommandManager.new()
	return setmetatable({_history = {}, _index = 0}, CommandManager)
end

function CommandManager:Execute(command)
	command:execute()
	table.insert(self._history, self._index + 1, command)
	self._index = self._index + 1
	for i = self._index + 1, #self._history do
		self._history[i] = nil
	end
end

function CommandManager:Undo()
	if self._index > 0 then
		self._history[self._index]:undo()
		self._index = self._index - 1
	end
end

function CommandManager:Redo()
	if self._index < #self._history then
		self._index = self._index + 1
		self._history[self._index]:execute()
	end
end

return {Command = Command, CommandManager = CommandManager}
]],
			use_cases = {"Undo/redo", "Macro recording", "Replay systems", "Action queuing"},
			pros = {"Undo support", "Serializable", "Composable"},
			cons = {"Memory for history", "State capture complexity"},
		},
		["Factory"] = {
			description = "Create objects without specifying exact class",
			template = [[
local Factory = {}
Factory.__index = Factory

function Factory.new()
	return setmetatable({_registry = {}}, Factory)
end

function Factory:Register(name, creator)
	self._registry[name] = creator
end

function Factory:Create(name, ...)
	local creator = self._registry[name]
	if not creator then error("Unknown type: " .. name) end
	return creator(...)
end

return Factory
]],
			use_cases = {"Enemy types", "Item generation", "Level objects", "UI widgets"},
			pros = {"Decouples creation", "Extensible", "Configurable"},
			cons = {"Indirection", "Registry management"},
		},
		["Builder"] = {
			description = "Step-by-step construction of complex objects",
			template = [[
local Builder = {}
Builder.__index = Builder

function Builder.new()
	return setmetatable({_props = {}}, Builder)
end

function Builder:SetProperty(name, value)
	self._props[name] = value
	return self
end

function Builder:Build()
	local obj = Instance.new(self._className)
	for k, v in pairs(self._props) do
		obj[k] = v
	end
	return obj
end

local PartBuilder = setmetatable({_className = "Part"}, {__index = Builder})
function PartBuilder.new() return setmetatable({_props = {}, _className = "Part"}, PartBuilder) end
function PartBuilder:Size(v) return self:SetProperty("Size", v) end
function PartBuilder:Position(v) return self:SetProperty("Position", v) end
function PartBuilder:Color(v) return self:SetProperty("Color", v) end
function PartBuilder:Anchored(v) return self:SetProperty("Anchored", v) end
function PartBuilder:Material(v) return self:SetProperty("Material", v) end

return {Builder = Builder, PartBuilder = PartBuilder}
]],
			use_cases = {"Complex Instance creation", "Configuration objects", "Data structures", "Test fixtures"},
			pros = {"Readable", "Fluent API", "Default values", "Validation"},
			cons = {"Verbose for simple objects", "Builder maintenance"},
		},
		["Dependency Injection"] = {
			description = "Provide dependencies rather than creating them",
			template = [[
local Container = {}
Container.__index = Container

function Container.new()
	return setmetatable({_services = {}, _singletons = {}}, Container)
end

function Container:Register(name, factory, isSingleton)
	self._services[name] = {factory = factory, singleton = isSingleton}
end

function Container:Resolve(name)
	local service = self._services[name]
	if not service then error("Service not registered: " .. name) end
	if service.singleton then
		if not self._singletons[name] then
			self._singletons[name] = service.factory(self)
		end
		return self._singletons[name]
	else
		return service.factory(self)
	end
end

local function Inject(dependencies)
	return function(target)
		for _, dep in ipairs(dependencies) do
			target[dep] = Container:Resolve(dep)
		end
		return target
	end
end

return {Container = Container, Inject = Inject}
]],
			use_cases = {"Service layer", "Testing with mocks", "Modular architecture", "Plugin systems"},
			pros = {"Testable", "Decoupled", "Configurable", "Explicit dependencies"},
			cons = {"Container overhead", "Bootstrap complexity", "Runtime resolution"},
		},
	}
end

function Knowledge:load_best_practices()
	self.best_practices = {
		["Type Safety"] = {
			rules = {
				"Use type annotations for all function parameters and returns",
				"Define custom types for complex data structures",
				"Use `::` for inline type assertions when needed",
				"Enable strict mode with `--!strict` at file top",
				"Use generics for reusable components",
				"Prefer `type` over `interface` for unions and primitives",
			},
			examples = {
				good = [[
--!strict
type PlayerData = {
	userId: number,
	username: string,
	stats: {kills: number, deaths: number},
}

local function processPlayer(data: PlayerData): boolean
	return data.stats.kills > data.stats.deaths
end
]],
				bad = [[
local function processPlayer(data)
	return data.stats.kills > data.stats.deaths
end
]],
			},
		},
		["Performance"] = {
			rules = {
				"Use `task.wait()` instead of `wait()`",
				"Use `task.spawn()` instead of `spawn()`",
				"Use `task.delay()` instead of `delay()`",
				"Use `task.defer()` for next-frame execution",
				"Cache `game:GetService()` results",
				"Reuse objects via pooling instead of creating/destroying",
				"Minimize property reads/writes in loops",
				"Use `RunService.Heartbeat` for per-frame logic",
				"Batch updates to reduce replication",
				"Use `CollectionService` tags instead of name searching",
			},
			examples = {
				good = [[
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local pooledParts = {}
local function getPart()
	return table.remove(pooledParts) or Instance.new("Part")
end

RunService.Heartbeat:Connect(function(dt)
	-- per-frame logic
end)
]],
				bad = [[
while true do
	wait(0.1)
	local part = Instance.new("Part")
	part:Destroy()
end
]],
			},
		},
		["Security"] = {
			rules = {
				"Never trust client input - validate on server",
				"Use RemoteEvents/RemoteFunctions with server-side validation",
				"Sanitize all user-provided strings before use",
				"Rate-limit remote calls to prevent abuse",
				"Use `FilterStringAsync` for chat/user content",
				"Never expose sensitive data to client",
				"Use server-authoritative architecture",
				"Validate ownership before allowing actions",
				"Use `RunContext` appropriately (Client/Server)",
				"Never use `loadstring` on untrusted code",
			},
			examples = {
				good = [[
-- Server Script
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local remote = ReplicatedStorage:WaitForChild("PurchaseItem")

remote.OnServerEvent:Connect(function(player, itemId)
	local profile = getPlayerProfile(player)
	if not profile then return end

	local item = ItemDatabase[itemId]
	if not item then return end

	if profile.currency < item.price then return end

	profile.currency = profile.currency - item.price
	grantItem(player, itemId)
end)
]],
				bad = [[
-- Client Script (VULNERABLE)
remote:FireServer("AdminItem", 999999)
-- Server blindly trusts client
]],
			},
		},
		["Code Organization"] = {
			rules = {
				"One module per file",
				"Group related functionality in folders",
				"Use clear, descriptive names",
				"Separate configuration from logic",
				"Keep functions small and focused",
				"Use consistent naming conventions",
				"Document public APIs with type annotations",
				"Avoid circular dependencies",
				"Use `require` at module top level",
				"Export only what's needed",
			},
			examples = {
				good = [[
-- WeaponSystem/Server/WeaponHandler.server.lua
local WeaponConfig = require(script.Parent.WeaponConfig)
local DamageService = require(script.Parent.Services.DamageService)
local HitValidation = require(script.Parent.Validation.HitValidation)

local WeaponHandler = {}

function WeaponHandler.Fire(player: Player, weaponData: WeaponConfig.Weapon, origin: Vector3, direction: Vector3)
	-- implementation
end

return WeaponHandler
]],
				bad = [[
-- everything in one giant script
local function doEverything()
	-- 500 lines
end
]],
			},
		},
		["Error Handling"] = {
			rules = {
				"Use `pcall` for operations that can fail",
				"Use `xpcall` with custom error handlers",
				"Check return values from async operations",
				"Log errors with context for debugging",
				"Fail gracefully - don't break the game",
				"Use `assert` for programming errors",
				"Return Result types for fallible operations",
			},
			examples = {
				good = [[
local function safeGetDataStore(key: string): (boolean, any)
	local success, result = pcall(function()
		return DataStore:GetAsync(key)
	end)
	if not success then
		warn("DataStore error for " .. key .. ": " .. tostring(result))
		return false, nil
	end
	return true, result
end
]],
				bad = [[
local data = DataStore:GetAsync(key) -- crashes if fails
]],
			},
		},
		["Memory Management"] = {
			rules = {
				"Disconnect events when objects are destroyed",
				"Set references to nil after use",
				"Use weak tables for caches",
				"Avoid closures capturing large objects",
				"Clean up threads with `task.cancel`",
				"Use `Destroy()` on Instances when done",
				"Monitor memory with `Stats:GetMemoryUsageMb()`",
			},
			examples = {
				good = [[
local connections = {}

function setupPlayer(player)
	connections[player] = player.CharacterAdded:Connect(function(char)
		-- handle character
	end)

	player.AncestryChanged:Connect(function(_, parent)
		if not parent then
			if connections[player] then
				connections[player]:Disconnect()
				connections[player] = nil
			end
		end
	end)
end
]],
				bad = [[
Player.CharacterAdded:Connect(function(char)
	-- never disconnected, memory leak
end)
]],
			},
		},
	}
end

function Knowledge:load_security_patterns()
	self.security_patterns = {
		["Input Validation"] = {
			description = "Validate all external input",
			patterns = {
				"Type checking: `assert(typeof(input) == \"expected\")`",
				"Range validation: `assert(input >= min and input <= max)`",
				"String sanitization: `string.gsub(input, \"[%c%z]\", \"\")`",
				"Whitelist allowed values: `assert(allowed[input])`",
				"Length limits: `assert(#input <= MAX_LENGTH)`",
			},
		},
		["Rate Limiting"] = {
			description = "Prevent abuse via frequency limits",
			patterns = {
				"Token bucket per player",
				"Sliding window counter",
				"Exponential backoff on violations",
				"Global and per-action limits",
			},
		},
		["Authority"] = {
			description = "Server-authoritative decisions",
			patterns = {
				"Server validates all client requests",
				"Client sends intent, server executes",
				"Replicate results, not state changes",
				"Anti-cheat: server-side sanity checks",
			},
		},
		["Data Protection"] = {
			description = "Protect sensitive information",
			patterns = {
				"Never send passwords/tokens to client",
				"Use DataStore with appropriate scope",
				"Encrypt sensitive data at rest",
				"Minimize data replicated to client",
			},
		},
	}
end

function Knowledge:load_performance_patterns()
	self.performance_patterns = {
		["Object Pooling"] = {
			description = "Reuse instances to avoid GC",
			implementation = [[
local Pool = {}
Pool.__index = Pool

function Pool.new(createFn, resetFn, size)
	local self = setmetatable({
		create = createFn,
		reset = resetFn,
		available = {},
		inUse = {},
	}, Pool)
	for i = 1, size or 10 do
		table.insert(self.available, createFn())
	end
	return self
end

function Pool:Get()
	local obj = table.remove(self.available)
	if not obj then obj = self.create() end
	self.inUse[obj] = true
	return obj
end

function Pool:Return(obj)
	if self.inUse[obj] then
		self.inUse[obj] = nil
		self.reset(obj)
		table.insert(self.available, obj)
	end
end
]],
		},
		["Caching"] = {
			description = "Memoize expensive computations",
			implementation = [[
local Cache = {}
Cache.__index = Cache

function Cache.new(ttl)
	return setmetatable({
		data = {},
		ttl = ttl or 300,
	}, Cache)
end

function Cache:Get(key, computeFn)
	local entry = self.data[key]
	local now = os.time()
	if entry and (now - entry.time) < self.ttl then
		return entry.value
	end
	local value = computeFn()
	self.data[key] = {value = value, time = now}
	return value
end

function Cache:Invalidate(key)
	self.data[key] = nil
end
]],
		},
		["Batching"] = {
			description = "Combine multiple operations",
			implementation = [[
local BatchProcessor = {}
BatchProcessor.__index = BatchProcessor

function BatchProcessor.new(processFn, maxSize, maxWait)
	return setmetatable({
		process = processFn,
		maxSize = maxSize or 50,
		maxWait = maxWait or 0.1,
		queue = {},
		timer = nil,
	}, BatchProcessor)
end

function BatchProcessor:Add(item)
	table.insert(self.queue, item)
	if #self.queue >= self.maxSize then
		self:Flush()
	elseif not self.timer then
		self.timer = task.delay(self.maxWait, function()
			self.timer = nil
			self:Flush()
		end)
	end
end

function BatchProcessor:Flush()
	if #self.queue == 0 then return end
	local batch = self.queue
	self.queue = {}
	self.process(batch)
end
]],
		},
		["Lazy Loading"] = {
			description = "Defer initialization until needed",
			implementation = [[
local Lazy = {}
Lazy.__index = Lazy

function Lazy.new(initFn)
	return setmetatable({
		init = initFn,
		value = nil,
		initialized = false,
	}, Lazy)
end

function Lazy:Get()
	if not self.initialized then
		self.value = self.init()
		self.initialized = true
	end
	return self.value
end

function Lazy:Reset()
	self.value = nil
	self.initialized = false
end
]],
		},
	}
end

function Knowledge:get_api(class_name)
	if not class_name then
		return {services = self.service_database, classes = self.class_database, enums = self.enum_database}
	end

	local lower = string.lower(class_name)
	for name, data in pairs(self.service_database) do
		if string.lower(name) == lower then
			return {type = "Service", name = name, data = data}
		end
	end
	for name, data in pairs(self.class_database) do
		if string.lower(name) == lower then
			return {type = "Class", name = name, data = data}
		end
	end
	return nil
end

function Knowledge:search(query)
	local results = {}
	local lower = string.lower(query)

	for name, data in pairs(self.service_database) do
		if string.find(string.lower(name), lower, 1, true) or string.find(string.lower(data.description), lower, 1, true) then
			table.insert(results, {
				title = name,
				type = "Service",
				summary = data.description,
				relevance = 1.0,
			})
		end
	end

	for name, data in pairs(self.class_database) do
		if string.find(string.lower(name), lower, 1, true) then
			table.insert(results, {
				title = name,
				type = "Class",
				summary = "Extends " .. data.superclass,
				relevance = 0.9,
			})
		end
	end

	for name, data in pairs(self.pattern_database) do
		if string.find(string.lower(name), lower, 1, true) or string.find(string.lower(data.description), lower, 1, true) then
			table.insert(results, {
				title = name,
				type = "Pattern",
				summary = data.description,
				relevance = 0.8,
				code_example = data.template,
			})
		end
	end

	for category, data in pairs(self.best_practices) do
		if string.find(string.lower(category), lower, 1, true) then
			table.insert(results, {
				title = category,
				type = "Best Practice",
				summary = "Rules: " .. table.concat(data.rules, "; "),
				relevance = 0.7,
			})
		end
	end

	table.sort(results, function(a, b) return a.relevance > b.relevance end)
	return results
end

function Knowledge:get_pattern(name)
	return self.pattern_database[name]
end

function Knowledge:get_best_practice(category)
	return self.best_practices[category]
end

function Knowledge:get_security_pattern(name)
	return self.security_patterns[name]
end

function Knowledge:get_performance_pattern(name)
	return self.performance_patterns[name]
end

function Knowledge:validate_api_usage(code)
	local issues = {}

	for pattern, replacement in pairs({
		["wait%("] = "task.wait()",
		["spawn%("] = "task.spawn()",
		["delay%("] = "task.delay()",
		["Game%."] = "game.",
		["Workspace%."] = "workspace.",
		["Players%."] = "game:GetService('Players').",
		["math.randomseed"] = "task.spawn(function() math.randomseed(os.time()) end)",
		["loadstring"] = "-- Avoid loadstring",
		["getfenv"] = "-- Avoid getfenv",
		["setfenv"] = "-- Avoid setfenv",
	}) do
		if string.find(code, pattern) then
			table.insert(issues, {
				type = "deprecated_api",
				pattern = pattern,
				recommendation = "Use " .. replacement .. " instead",
				severity = "medium",
			})
		end
	end

	return issues
end

return Knowledge