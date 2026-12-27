using UnrealBuildTool;
using System.IO;

public class HD2DTactical : ModuleRules
{
	public HD2DTactical(ReadOnlyTargetRules Target) : base(Target)
	{
		PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
		CppStandard = CppStandardVersion.Cpp20;
		bEnableExceptions = false;

		PublicDependencyModuleNames.AddRange(new string[]
		{
			"Core",
			"CoreUObject",
			"Engine",
			"InputCore",
			"Slate",
			"SlateCore",
			"Json",
			"JsonUtilities",
			"ImageWrapper",
			"ImageCore",
			"RenderCore",
			"RHI",
			"Paper2D",
			"ProceduralMeshComponent"
		});

		PrivateIncludePaths.Add(Path.Combine(ModuleDirectory, "Core"));
		PrivateIncludePaths.Add(Path.Combine(ModuleDirectory, "Game"));
		PrivateIncludePaths.Add(Path.Combine(ModuleDirectory, "UI"));
	}
}
