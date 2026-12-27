#include "SpriteTextureLoader.h"

#include "HD2DTactical.h"
#include "Engine/Texture2D.h"
#include "HAL/UnrealMemory.h"
#include "ImageCore.h"
#include "ImageUtils.h"
#include "Misc/FileHelper.h"
#include "Misc/Paths.h"
#include "PixelFormat.h"
#include "TextureResource.h"

UTexture2D* FSpriteTextureLoader::LoadPngTexture(const FString& AbsolutePath)
{
	TArray<uint8> FileData;
	if (!FFileHelper::LoadFileToArray(FileData, *AbsolutePath) || FileData.Num() == 0)
	{
		UE_LOG(LogHD2DTactical, Warning, TEXT("PNG not found: %s"), *AbsolutePath);
		return nullptr;
	}

	FImage Image;
	if (!FImageUtils::DecompressImage(FileData.GetData(), FileData.Num(), Image) || Image.SizeX <= 0 || Image.SizeY <= 0)
	{
		UE_LOG(LogHD2DTactical, Warning, TEXT("Failed to decode PNG: %s"), *AbsolutePath);
		return nullptr;
	}

	if (Image.Format != ERawImageFormat::BGRA8)
	{
		Image.ChangeFormat(ERawImageFormat::BGRA8, EGammaSpace::sRGB);
	}

	UTexture2D* Texture = UTexture2D::CreateTransientFromImage(&Image);
	if (!Texture)
	{
		Texture = UTexture2D::CreateTransient(Image.SizeX, Image.SizeY, PF_B8G8R8A8);
		if (!Texture)
		{
			return nullptr;
		}

		FTexturePlatformData* PlatformData = Texture->GetPlatformData();
		if (!PlatformData || PlatformData->Mips.Num() == 0)
		{
			return nullptr;
		}

		const int64 ByteCount = Image.RawData.Num();
		void* MipData = PlatformData->Mips[0].BulkData.Lock(LOCK_READ_WRITE);
		FMemory::Memcpy(MipData, Image.RawData.GetData(), static_cast<SIZE_T>(ByteCount));
		PlatformData->Mips[0].BulkData.Unlock();
	}

	Texture->Filter = TF_Nearest;
	Texture->MipGenSettings = TMGS_NoMipmaps;
	Texture->CompressionSettings = TC_EditorIcon;
	Texture->SRGB = true;
	Texture->NeverStream = true;
	Texture->AddressX = TA_Clamp;
	Texture->AddressY = TA_Clamp;
	Texture->LODGroup = TEXTUREGROUP_Pixels2D;
	Texture->UpdateResource();
	Texture->AddToRoot();
	return Texture;
}

FString FSpriteTextureLoader::ResolveSpritePath(const FString& ClassId, const FString& SheetName)
{
	const FString FileName = SheetName + TEXT(".png");
	const TArray<FString> Candidates = {
		FPaths::ConvertRelativePathToFull(FPaths::ProjectDir() / TEXT("../assets/sprites/classes") / ClassId / FileName),
		FPaths::ConvertRelativePathToFull(FPaths::ProjectContentDir() / TEXT("Sprites/classes") / ClassId / FileName),
		FPaths::ConvertRelativePathToFull(FPaths::ProjectContentDir() / TEXT("Sprites") / ClassId / FileName)
	};
	for (const FString& Path : Candidates)
	{
		if (FPaths::FileExists(Path))
		{
			return Path;
		}
	}
	return Candidates[0];
}

FString FSpriteTextureLoader::ResolvePortraitPath(const FString& ClassId)
{
	const FString FileName = ClassId + TEXT(".png");
	const TArray<FString> Candidates = {
		FPaths::ConvertRelativePathToFull(FPaths::ProjectDir() / TEXT("../assets/portraits/unique") / FileName),
		FPaths::ConvertRelativePathToFull(FPaths::ProjectContentDir() / TEXT("Portraits/unique") / FileName),
		FPaths::ConvertRelativePathToFull(FPaths::ProjectContentDir() / TEXT("Sprites/portraits") / FileName)
	};
	for (const FString& Path : Candidates)
	{
		if (FPaths::FileExists(Path))
		{
			return Path;
		}
	}
	return Candidates[0];
}

FString FSpriteTextureLoader::ResolveDataDirectory()
{
	const TArray<FString> Candidates = {
		FPaths::ConvertRelativePathToFull(FPaths::ProjectContentDir() / TEXT("Data/D5")),
		FPaths::ConvertRelativePathToFull(FPaths::ProjectDir() / TEXT("Content/Data/D5"))
	};
	for (const FString& Path : Candidates)
	{
		if (FPaths::FileExists(Path / TEXT("classes_d5.json")))
		{
			return Path;
		}
	}
	return Candidates[0];
}
