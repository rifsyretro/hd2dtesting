#include "TacticalCameraPawn.h"

#include "Camera/CameraComponent.h"
#include "Components/InputComponent.h"
#include "Components/SceneComponent.h"
#include "Engine/World.h"

ATacticalCameraPawn::ATacticalCameraPawn()
{
	PrimaryActorTick.bCanEverTick = true;
	Root = CreateDefaultSubobject<USceneComponent>(TEXT("Root"));
	SetRootComponent(Root);
	Camera = CreateDefaultSubobject<UCameraComponent>(TEXT("Camera"));
	Camera->SetupAttachment(Root);
	Camera->bUsePawnControlRotation = false;
	Camera->SetFieldOfView(38.f);
	AutoPossessPlayer = EAutoReceiveInput::Player0;
}

void ATacticalCameraPawn::SetupPlayerInputComponent(UInputComponent* PlayerInputComponent)
{
	Super::SetupPlayerInputComponent(PlayerInputComponent);
}

void ATacticalCameraPawn::AddPan(const FVector2D& Axis, float DeltaSeconds)
{
	if (Axis.IsNearlyZero())
	{
		return;
	}
	const float PanSpeed = 800.f * DeltaSeconds * (Distance / 1600.f);
	const float Yaw = static_cast<float>(YawSteps) * PI * 0.5f;
	const FVector Rotated(
		Axis.X * FMath::Cos(Yaw) - Axis.Y * FMath::Sin(Yaw),
		Axis.X * FMath::Sin(Yaw) + Axis.Y * FMath::Cos(Yaw),
		0.f);
	Pan += Rotated.GetSafeNormal() * PanSpeed;
	Pan.X = FMath::Clamp(Pan.X, -800.f, 800.f);
	Pan.Y = FMath::Clamp(Pan.Y, -800.f, 800.f);
}

void ATacticalCameraPawn::RotateSteps(int32 Dir)
{
	YawSteps = (YawSteps + Dir) % 4;
	if (YawSteps < 0)
	{
		YawSteps += 4;
	}
	OnYawChanged.Broadcast(YawSteps);
}

void ATacticalCameraPawn::AddZoom(float WheelDelta)
{
	Distance = FMath::Clamp(Distance - WheelDelta * 110.f, 800.f, 2800.f);
}

void ATacticalCameraPawn::ApplyTransform()
{
	const float Desired = 45.f + static_cast<float>(YawSteps) * 90.f;
	YawTarget = FMath::FInterpTo(YawTarget, Desired, GetWorld() ? GetWorld()->GetDeltaSeconds() : 0.016f, 10.f);
	const float YawRad = FMath::DegreesToRadians(YawTarget);
	const float PitchRad = FMath::DegreesToRadians(Pitch);
	const FVector Offset(
		FMath::Cos(PitchRad) * FMath::Sin(YawRad),
		FMath::Cos(PitchRad) * FMath::Cos(YawRad),
		-FMath::Sin(PitchRad));
	const FVector CamLoc = Pan + Offset * Distance;
	Camera->SetWorldLocation(CamLoc);
	Camera->SetWorldRotation((Pan - CamLoc).Rotation());
}

void ATacticalCameraPawn::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	ApplyTransform();
}
