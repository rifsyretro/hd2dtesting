using UnrealBuildTool;
using System.Collections.Generic;

public class HD2DTacticalEditorTarget : TargetRules
{
	public HD2DTacticalEditorTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Editor;
		DefaultBuildSettings = BuildSettingsVersion.V6;
		IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
		ExtraModuleNames.Add("HD2DTactical");
	}
}
