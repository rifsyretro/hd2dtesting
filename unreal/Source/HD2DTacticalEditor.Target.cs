using UnrealBuildTool;
using System.Collections.Generic;

public class HD2DTacticalEditorTarget : TargetRules
{
	public HD2DTacticalEditorTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Editor;
		DefaultBuildSettings = BuildSettingsVersion.V5;
		IncludeOrderVersion = EngineIncludeOrderVersion.Unreal5_4;
		ExtraModuleNames.Add("HD2DTactical");
	}
}
