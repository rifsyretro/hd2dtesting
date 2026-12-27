#pragma once

#include "CoreMinimal.h"
#include "GameFramework/PlayerController.h"
#include "TacticalPlayerController.generated.h"

class ATacticalCameraPawn;
class ATacticalGameMode;
class ATacticalGridActor;

UCLASS()
class HD2DTACTICAL_API ATacticalPlayerController : public APlayerController
{
	GENERATED_BODY()

public:
	ATacticalPlayerController();

	virtual void BeginPlay() override;
	virtual void PlayerTick(float DeltaTime) override;
	virtual void SetupInputComponent() override;

	void HandleTileClicked(FIntPoint Tile);
	void SetStatus(const FString& Text);

private:
	void OnLeftClick();
	void OnRightClick();
	void OnRotateLeft();
	void OnRotateRight();
	void OnCancel();
	FIntPoint HoveredTile() const;

	FIntPoint LastHover = FIntPoint(-1, -1);
};
