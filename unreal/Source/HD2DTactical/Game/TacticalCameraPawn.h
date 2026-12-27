#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Pawn.h"
#include "TacticalCameraPawn.generated.h"

class UCameraComponent;
class UInputComponent;
class USceneComponent;

UCLASS()
class HD2DTACTICAL_API ATacticalCameraPawn : public APawn
{
	GENERATED_BODY()

public:
	ATacticalCameraPawn();

	virtual void Tick(float DeltaSeconds) override;
	virtual void SetupPlayerInputComponent(UInputComponent* PlayerInputComponent) override;

	void AddPan(const FVector2D& Axis, float DeltaSeconds);
	void RotateSteps(int32 Dir);
	void AddZoom(float WheelDelta);
	int32 GetYawSteps() const { return YawSteps; }

	DECLARE_MULTICAST_DELEGATE_OneParam(FOnYawChanged, int32);
	FOnYawChanged OnYawChanged;

private:
	void ApplyTransform();

	UPROPERTY()
	TObjectPtr<USceneComponent> Root;

	UPROPERTY()
	TObjectPtr<UCameraComponent> Camera;

	int32 YawSteps = 0;
	float YawTarget = 45.f;
	float Pitch = -38.f;
	float Distance = 2200.f;
	FVector Pan = FVector(40.f, 120.f, 0.f);
};
