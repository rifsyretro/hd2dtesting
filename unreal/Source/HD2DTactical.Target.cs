using UnrealBuildTool;
using System.Collections.Generic;

public class HD2DTacticalTarget : TargetRules
{
	public HD2DTacticalTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Game;
		DefaultBuildSettings = BuildSettingsVersion.V6;
		IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
		ExtraModuleNames.Add("HD2DTactical");
	}
}
