#pragma once

#include "CoreMinimal.h"

class UTexture2D;

class FSpriteTextureLoader
{
public:
	static UTexture2D* LoadPngTexture(const FString& AbsolutePath);
	static FString ResolveSpritePath(const FString& ClassId, const FString& SheetName);
	static FString ResolvePortraitPath(const FString& ClassId);
	static FString ResolveDataDirectory();
};
