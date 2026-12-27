#include "D5DataSubsystem.h"

#include "D5Database.h"
#include "HD2DConvert.h"
#include "HD2DTactical.h"
#include "SpriteTextureLoader.h"
#include "TacticalBattle.h"

#include <string>

struct UD5DataSubsystem::FImpl
{
	hd2d::D5Database DatabaseStorage;
	TUniquePtr<hd2d::TacticalBattle> Battle;
};

UD5DataSubsystem::UD5DataSubsystem() = default;
UD5DataSubsystem::~UD5DataSubsystem() = default;

void UD5DataSubsystem::Initialize(FSubsystemCollectionBase& Collection)
{
	Super::Initialize(Collection);
	Impl = MakeUnique<FImpl>();
	std::string Error;
	const FString Dir = FSpriteTextureLoader::ResolveDataDirectory();
	bReady = Impl->DatabaseStorage.load_from_directory(HD2DToStd(Dir), Error);
	LastError = HD2DToFString(Error);
	if (bReady)
	{
		UE_LOG(LogHD2DTactical, Log, TEXT("Loaded D5 database from %s (%d classes, %d weapons, %d skills)"),
			*Dir, Impl->DatabaseStorage.class_count(), Impl->DatabaseStorage.weapon_count(), Impl->DatabaseStorage.skill_count());
		EnsureBattle();
	}
	else
	{
		UE_LOG(LogHD2DTactical, Error, TEXT("Failed to load D5 database from %s: %s"), *Dir, *LastError);
	}
}

void UD5DataSubsystem::Deinitialize()
{
	Impl.Reset();
	Super::Deinitialize();
}

hd2d::D5Database& UD5DataSubsystem::Database()
{
	check(Impl.IsValid());
	return Impl->DatabaseStorage;
}

hd2d::TacticalBattle* UD5DataSubsystem::GetBattle()
{
	return Impl.IsValid() ? Impl->Battle.Get() : nullptr;
}

void UD5DataSubsystem::EnsureBattle()
{
	if (Impl.IsValid() && !Impl->Battle.IsValid() && bReady)
	{
		Impl->Battle = MakeUnique<hd2d::TacticalBattle>(Impl->DatabaseStorage);
		Impl->Battle->reset();
	}
}
