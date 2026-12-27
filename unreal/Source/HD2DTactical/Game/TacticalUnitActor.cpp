#include "TacticalUnitActor.h"

#include "D5Types.h"
#include "HD2DConvert.h"
#include "SpriteTextureLoader.h"
#include "Camera/PlayerCameraManager.h"
#include "Components/SceneComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "Engine/Texture2D.h"
#include "Kismet/GameplayStatics.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Materials/MaterialInterface.h"
#include "ProceduralMeshComponent.h"
#include "UObject/ConstructorHelpers.h"

namespace
{
	constexpr int32 CellW = 120;
	constexpr int32 CellH = 192;
	constexpr int32 SheetW = 480;
	constexpr int32 SheetH = 1728;

	int32 AnimRow(const FString& Name)
	{
		if (Name == TEXT("stand")) return 0;
		if (Name == TEXT("idle")) return 1;
		if (Name == TEXT("walk")) return 2;
		if (Name == TEXT("dash")) return 3;
		if (Name == TEXT("jump")) return 4;
		if (Name == TEXT("damage")) return 5;
		if (Name == TEXT("attack")) return 6;
		if (Name == TEXT("lift")) return 7;
		if (Name == TEXT("throw")) return 8;
		return 1;
	}

	int32 AnimFrames(const FString& Name)
	{
		if (Name == TEXT("stand")) return 1;
		if (Name == TEXT("damage") || Name == TEXT("lift")) return 2;
		return 4;
	}

	FLinearColor TierTint(int32 InTier, int32 InTeam)
	{
		const float Boost = 0.04f * static_cast<float>(FMath::Clamp(InTier, 1, 6) - 1);
		FLinearColor Tint(1.f + Boost, 1.f + Boost * 0.6f, 1.f + Boost * 0.3f, 1.f);
		if (InTeam == 1)
		{
			Tint.G *= 0.82f;
			Tint.B *= 0.82f;
		}
		return Tint;
	}
}

ATacticalUnitActor::ATacticalUnitActor()
{
	PrimaryActorTick.bCanEverTick = true;
	Root = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));
	SetRootComponent(Root);

	Billboard = CreateDefaultSubobject<UProceduralMeshComponent>(TEXT("Billboard"));
	Billboard->SetupAttachment(Root);
	Billboard->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	Billboard->SetCastShadow(true);

	Shadow = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Shadow"));
	Shadow->SetupAttachment(Root);
	SelectRing = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("SelectRing"));
	SelectRing->SetupAttachment(Root);
	SelectRing->SetVisibility(false);

	static ConstructorHelpers::FObjectFinder<UStaticMesh> CylFinder(TEXT("/Engine/BasicShapes/Cylinder.Cylinder"));
	if (CylFinder.Succeeded())
	{
		Shadow->SetStaticMesh(CylFinder.Object);
		SelectRing->SetStaticMesh(CylFinder.Object);
	}
	Shadow->SetRelativeScale3D(FVector(0.55f, 0.55f, 0.02f));
	Shadow->SetRelativeLocation(FVector(0.f, 0.f, 2.f));
	Shadow->SetCollisionEnabled(ECollisionEnabled::NoCollision);
	SelectRing->SetRelativeScale3D(FVector(0.7f, 0.7f, 0.03f));
	SelectRing->SetRelativeLocation(FVector(0.f, 0.f, 4.f));
	SelectRing->SetCollisionEnabled(ECollisionEnabled::NoCollision);
}

UMaterialInstanceDynamic* ATacticalUnitActor::MakeSpriteMaterial(UTexture2D* Texture)
{
	UMaterialInterface* Base = LoadObject<UMaterialInterface>(nullptr, TEXT("/Paper2D/TranslucentUnlitSpriteMaterial.TranslucentUnlitSpriteMaterial"));
	if (!Base)
	{
		Base = LoadObject<UMaterialInterface>(nullptr, TEXT("/Paper2D/OpaqueUnlitSpriteMaterial.OpaqueUnlitSpriteMaterial"));
	}
	if (!Base)
	{
		Base = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/EngineMaterials/DefaultTextMaterialOpaque.DefaultTextMaterialOpaque"));
	}
	if (!Base)
	{
		Base = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
	}
	if (!Base)
	{
		return nullptr;
	}
	UMaterialInstanceDynamic* MID = UMaterialInstanceDynamic::Create(Base, this);
	if (Texture)
	{
		MID->SetTextureParameterValue(TEXT("SpriteTexture"), Texture);
		MID->SetTextureParameterValue(TEXT("Texture"), Texture);
		MID->SetTextureParameterValue(TEXT("FontTexture"), Texture);
	}
	MID->SetVectorParameterValue(TEXT("Tint"), TierTint(Tier, Team));
	MID->SetVectorParameterValue(TEXT("Color"), TierTint(Tier, Team));
	return MID;
}

void ATacticalUnitActor::LoadSheets()
{
	FrontTex = FSpriteTextureLoader::LoadPngTexture(FSpriteTextureLoader::ResolveSpritePath(ClassId, TEXT("front_dl")));
	BackTex = FSpriteTextureLoader::LoadPngTexture(FSpriteTextureLoader::ResolveSpritePath(ClassId, TEXT("back_ul")));
}

void ATacticalUnitActor::SetupFromUnit(const hd2d::UnitState& Unit)
{
	UnitId = HD2DToFString(Unit.id);
	ClassId = HD2DToFString(Unit.class_id);
	Tier = Unit.tier;
	Team = Unit.team == hd2d::Team::Enemy ? 1 : 0;
	LoadSheets();
	SpriteMID = MakeSpriteMaterial(FrontTex);
	if (SpriteMID)
	{
		Billboard->SetMaterial(0, SpriteMID);
	}
	if (UMaterialInterface* ShapeMat = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial")))
	{
		UMaterialInstanceDynamic* ShadowMID = UMaterialInstanceDynamic::Create(ShapeMat, this);
		ShadowMID->SetVectorParameterValue(TEXT("Color"), FLinearColor(0.f, 0.f, 0.f, 0.4f));
		Shadow->SetMaterial(0, ShadowMID);
		UMaterialInstanceDynamic* RingMID = UMaterialInstanceDynamic::Create(ShapeMat, this);
		RingMID->SetVectorParameterValue(TEXT("Color"), FLinearColor(1.f, 0.9f, 0.25f));
		SelectRing->SetMaterial(0, RingMID);
	}
	PlayAnim(TEXT("idle"));
	RebuildBillboard();
}

void ATacticalUnitActor::SyncFromUnit(const hd2d::UnitState& Unit, const FVector& StandLocation)
{
	const FVector Delta = StandLocation - LastLocation;
	if (!LastLocation.IsNearlyZero() && Delta.SizeSquared2D() > 4.f)
	{
		FaceWorldDelta(Delta);
		PlayAnim(TEXT("walk"));
	}
	LastLocation = StandLocation;
	SetActorLocation(StandLocation);
	SetActorHiddenInGame(!Unit.alive || !Unit.lifted_by.empty());
	if (!Unit.alive)
	{
		PlayAnim(TEXT("damage"));
	}
}

void ATacticalUnitActor::SetCameraYawSteps(int32 Steps)
{
	CameraYawSteps = ((Steps % 4) + 4) % 4;
	ApplyFacing();
}

void ATacticalUnitActor::PlayAnim(const FString& Name)
{
	if (AnimName != Name)
	{
		AnimName = Name;
		AnimFrame = 0;
		AnimTime = 0.f;
		RebuildBillboard();
	}
}

void ATacticalUnitActor::SetSelected(bool bSelected)
{
	SelectRing->SetVisibility(bSelected);
}

void ATacticalUnitActor::FaceWorldDelta(const FVector& Delta)
{
	const float Yaw = static_cast<float>(CameraYawSteps) * PI * 0.5f;
	const float Rx = Delta.X * FMath::Cos(Yaw) - Delta.Y * FMath::Sin(Yaw);
	const float Ry = Delta.X * FMath::Sin(Yaw) + Delta.Y * FMath::Cos(Yaw);
	if (FMath::Abs(Rx) >= FMath::Abs(Ry))
	{
		Facing = Rx >= 0.f ? TEXT("SE") : TEXT("NW");
	}
	else
	{
		Facing = Ry >= 0.f ? TEXT("SW") : TEXT("NE");
	}
	ApplyFacing();
}

void ATacticalUnitActor::ApplyFacing()
{
	if (Facing == TEXT("SW"))
	{
		bUseFront = true;
		bFlip = false;
	}
	else if (Facing == TEXT("SE"))
	{
		bUseFront = true;
		bFlip = true;
	}
	else if (Facing == TEXT("NW"))
	{
		bUseFront = false;
		bFlip = false;
	}
	else
	{
		bUseFront = false;
		bFlip = true;
	}
	UTexture2D* Tex = bUseFront ? FrontTex.Get() : BackTex.Get();
	if (SpriteMID && Tex)
	{
		SpriteMID->SetTextureParameterValue(TEXT("SpriteTexture"), Tex);
		SpriteMID->SetTextureParameterValue(TEXT("Texture"), Tex);
	}
	RebuildBillboard();
}

void ATacticalUnitActor::RebuildBillboard()
{
	const float Height = 180.f;
	const float Width = Height * static_cast<float>(CellW) / static_cast<float>(CellH);
	const int32 Row = AnimRow(AnimName);
	const int32 Frame = FMath::Clamp(AnimFrame, 0, 3);
	float U0 = static_cast<float>(Frame * CellW) / static_cast<float>(SheetW);
	float U1 = static_cast<float>((Frame + 1) * CellW) / static_cast<float>(SheetW);
	const float V0 = static_cast<float>(Row * CellH) / static_cast<float>(SheetH);
	const float V1 = static_cast<float>((Row + 1) * CellH) / static_cast<float>(SheetH);
	if (bFlip)
	{
		Swap(U0, U1);
	}

	TArray<FVector> Verts;
	TArray<int32> Tris;
	TArray<FVector> Normals;
	TArray<FVector2D> UV0;
	TArray<FLinearColor> Colors;
	TArray<FProcMeshTangent> Tangents;

	Verts.Add(FVector(-Width * 0.5f, 0.f, 0.f));
	Verts.Add(FVector(Width * 0.5f, 0.f, 0.f));
	Verts.Add(FVector(Width * 0.5f, 0.f, Height));
	Verts.Add(FVector(-Width * 0.5f, 0.f, Height));
	UV0.Add(FVector2D(U0, V1));
	UV0.Add(FVector2D(U1, V1));
	UV0.Add(FVector2D(U1, V0));
	UV0.Add(FVector2D(U0, V0));
	Tris.Append({0, 1, 2, 0, 2, 3});
	for (int32 i = 0; i < 4; ++i)
	{
		Normals.Add(FVector(0.f, -1.f, 0.f));
		Colors.Add(TierTint(Tier, Team));
		Tangents.Add(FProcMeshTangent(1.f, 0.f, 0.f));
	}
	Billboard->CreateMeshSection_LinearColor(0, Verts, Tris, Normals, UV0, Colors, Tangents, false);
	if (SpriteMID)
	{
		Billboard->SetMaterial(0, SpriteMID);
	}
}

void ATacticalUnitActor::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	AnimTime += DeltaSeconds;
	const float FPS = (AnimName == TEXT("idle") || AnimName == TEXT("stand")) ? 8.f : 10.f;
	const int32 Frames = AnimFrames(AnimName);
	const int32 Next = FMath::FloorToInt(AnimTime * FPS) % Frames;
	if (Next != AnimFrame)
	{
		AnimFrame = Next;
		RebuildBillboard();
	}

	if (APlayerCameraManager* Cam = UGameplayStatics::GetPlayerCameraManager(this, 0))
	{
		const FVector CamLoc = Cam->GetCameraLocation();
		FVector ToCam = CamLoc - GetActorLocation();
		ToCam.Z = 0.f;
		if (!ToCam.IsNearlyZero())
		{
			const FRotator Face = ToCam.Rotation();
			Billboard->SetWorldRotation(FRotator(0.f, Face.Yaw + 90.f, 0.f));
		}
	}

	if (AnimName == TEXT("walk") && AnimTime > 0.45f)
	{
		PlayAnim(TEXT("idle"));
	}
}
