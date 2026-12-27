#include "TacticalPlayerController.h"

#include "TacticalCameraPawn.h"
#include "TacticalGameMode.h"
#include "TacticalGridActor.h"
#include "Engine/World.h"
#include "InputCoreTypes.h"

ATacticalPlayerController::ATacticalPlayerController()
{
	bShowMouseCursor = true;
	bEnableClickEvents = true;
	bEnableMouseOverEvents = true;
	DefaultMouseCursor = EMouseCursor::Default;
}

void ATacticalPlayerController::BeginPlay()
{
	Super::BeginPlay();
	FInputModeGameAndUI Mode;
	Mode.SetLockMouseToViewportBehavior(EMouseLockMode::DoNotLock);
	Mode.SetHideCursorDuringCapture(false);
	SetInputMode(Mode);
}

void ATacticalPlayerController::SetupInputComponent()
{
	Super::SetupInputComponent();
	if (!InputComponent)
	{
		return;
	}
	// Camera rotate / click / cancel are polled in PlayerTick so a blank Entry map
	// still works even if Enhanced Input swallows legacy action mappings.
}

FIntPoint ATacticalPlayerController::HoveredTile() const
{
	ATacticalGameMode* GM = GetWorld() ? GetWorld()->GetAuthGameMode<ATacticalGameMode>() : nullptr;
	if (!GM || !GM->GetGrid())
	{
		return FIntPoint(-1, -1);
	}
	FVector WorldOrigin, WorldDir;
	if (!DeprojectMousePositionToWorld(WorldOrigin, WorldDir))
	{
		return FIntPoint(-1, -1);
	}
	return GM->GetGrid()->TraceTile(WorldOrigin, WorldOrigin + WorldDir * 20000.f);
}

void ATacticalPlayerController::PlayerTick(float DeltaTime)
{
	Super::PlayerTick(DeltaTime);

	ATacticalCameraPawn* Cam = Cast<ATacticalCameraPawn>(GetPawn());
	if (Cam)
	{
		FVector2D Axis = FVector2D::ZeroVector;
		if (IsInputKeyDown(EKeys::W) || IsInputKeyDown(EKeys::Up)) Axis.Y -= 1.f;
		if (IsInputKeyDown(EKeys::S) || IsInputKeyDown(EKeys::Down)) Axis.Y += 1.f;
		if (IsInputKeyDown(EKeys::A) || IsInputKeyDown(EKeys::Left)) Axis.X -= 1.f;
		if (IsInputKeyDown(EKeys::D) || IsInputKeyDown(EKeys::Right)) Axis.X += 1.f;
		Cam->AddPan(Axis, DeltaTime);
		if (WasInputKeyJustPressed(EKeys::MouseScrollUp))
		{
			Cam->AddZoom(1.f);
		}
		if (WasInputKeyJustPressed(EKeys::MouseScrollDown))
		{
			Cam->AddZoom(-1.f);
		}
		if (WasInputKeyJustPressed(EKeys::Q))
		{
			Cam->RotateSteps(-1);
		}
		if (WasInputKeyJustPressed(EKeys::E))
		{
			Cam->RotateSteps(1);
		}
	}

	const FIntPoint Hover = HoveredTile();
	if (Hover != LastHover)
	{
		LastHover = Hover;
		if (ATacticalGameMode* GM = GetWorld()->GetAuthGameMode<ATacticalGameMode>())
		{
			GM->HandleHover(Hover);
		}
	}

	if (WasInputKeyJustPressed(EKeys::LeftMouseButton))
	{
		OnLeftClick();
	}
	if (WasInputKeyJustPressed(EKeys::RightMouseButton) || WasInputKeyJustPressed(EKeys::Escape))
	{
		OnCancel();
	}
}

void ATacticalPlayerController::OnLeftClick()
{
	HandleTileClicked(HoveredTile());
}

void ATacticalPlayerController::HandleTileClicked(FIntPoint Tile)
{
	if (ATacticalGameMode* GM = GetWorld()->GetAuthGameMode<ATacticalGameMode>())
	{
		GM->HandleClick(Tile);
	}
}

void ATacticalPlayerController::OnRightClick()
{
	OnCancel();
}

void ATacticalPlayerController::OnCancel()
{
	if (ATacticalGameMode* GM = GetWorld()->GetAuthGameMode<ATacticalGameMode>())
	{
		GM->HandleCancel();
	}
}

void ATacticalPlayerController::OnRotateLeft()
{
	if (ATacticalCameraPawn* Cam = Cast<ATacticalCameraPawn>(GetPawn()))
	{
		Cam->RotateSteps(-1);
	}
}

void ATacticalPlayerController::OnRotateRight()
{
	if (ATacticalCameraPawn* Cam = Cast<ATacticalCameraPawn>(GetPawn()))
	{
		Cam->RotateSteps(1);
	}
}

void ATacticalPlayerController::SetStatus(const FString& Text)
{
	if (ATacticalGameMode* GM = GetWorld()->GetAuthGameMode<ATacticalGameMode>())
	{
		GM->SetHudStatus(Text);
	}
}
