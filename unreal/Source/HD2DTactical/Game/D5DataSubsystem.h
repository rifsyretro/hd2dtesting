#pragma once

#include "CoreMinimal.h"
#include "Subsystems/GameInstanceSubsystem.h"
#include "D5DataSubsystem.generated.h"

namespace hd2d
{
	class D5Database;
	class TacticalBattle;
}

UCLASS()
class HD2DTACTICAL_API UD5DataSubsystem : public UGameInstanceSubsystem
{
	GENERATED_BODY()

public:
	UD5DataSubsystem();
	virtual ~UD5DataSubsystem() override;

	virtual void Initialize(FSubsystemCollectionBase& Collection) override;
	virtual void Deinitialize() override;

	bool IsReady() const { return bReady; }
	hd2d::D5Database& Database();
	hd2d::TacticalBattle* GetBattle();
	void EnsureBattle();

	FString GetLastError() const { return LastError; }

private:
	struct FImpl;
	TUniquePtr<FImpl> Impl;
	bool bReady = false;
	FString LastError;
};
