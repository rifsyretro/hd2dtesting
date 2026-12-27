#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "TacticalUnitActor.generated.h"

namespace hd2d
{
	struct UnitState;
}

class UMaterialInstanceDynamic;
class UProceduralMeshComponent;
class USceneComponent;
class UStaticMeshComponent;
class UTexture2D;

UCLASS()
class HD2DTACTICAL_API ATacticalUnitActor : public AActor
{
	GENERATED_BODY()

public:
	ATacticalUnitActor();

	virtual void Tick(float DeltaSeconds) override;

	void SetupFromUnit(const hd2d::UnitState& Unit);
	void SyncFromUnit(const hd2d::UnitState& Unit, const FVector& StandLocation);
	void SetCameraYawSteps(int32 Steps);
	void PlayAnim(const FString& AnimName);
	void SetSelected(bool bSelected);

	FString UnitId;
	FString ClassId;

private:
	void LoadSheets();
	void RebuildBillboard();
	void ApplyFacing();
	void FaceWorldDelta(const FVector& Delta);
	UMaterialInstanceDynamic* MakeSpriteMaterial(UTexture2D* Texture);

	UPROPERTY()
	TObjectPtr<USceneComponent> Root;

	UPROPERTY()
	TObjectPtr<UProceduralMeshComponent> Billboard;

	UPROPERTY()
	TObjectPtr<UStaticMeshComponent> Shadow;

	UPROPERTY()
	TObjectPtr<UStaticMeshComponent> SelectRing;

	UPROPERTY()
	TObjectPtr<UTexture2D> FrontTex;

	UPROPERTY()
	TObjectPtr<UTexture2D> BackTex;

	UPROPERTY()
	TObjectPtr<UMaterialInstanceDynamic> SpriteMID;

	FString Facing = TEXT("SW");
	FString AnimName = TEXT("idle");
	int32 AnimFrame = 0;
	float AnimTime = 0.f;
	int32 CameraYawSteps = 0;
	int32 Tier = 1;
	int32 Team = 0;
	bool bUseFront = true;
	bool bFlip = false;
	FVector LastLocation = FVector::ZeroVector;
};
