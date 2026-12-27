#include "D5Database.h"
#include "TacticalBattle.h"
#include "TacticalCombatLogic.h"
#include "TacticalGridLogic.h"
#include "Misc/AutomationTest.h"
#include "Misc/Paths.h"
#include "SpriteTextureLoader.h"

#include <string>

#if WITH_DEV_AUTOMATION_TESTS

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FHD2DDatabaseAutomation, "HD2DTactical.Core.Database",
	EAutomationTestFlags::EditorContext | EAutomationTestFlags::EngineFilter)

bool FHD2DDatabaseAutomation::RunTest(const FString& Parameters)
{
	hd2d::D5Database DB;
	std::string Error;
	const FString Dir = FSpriteTextureLoader::ResolveDataDirectory();
	const bool bLoaded = DB.load_from_directory(TCHAR_TO_UTF8(*Dir), Error);
	TestTrue(TEXT("D5 JSON database loads"), bLoaded);
	TestEqual(TEXT("48 classes"), DB.class_count(), 48);
	TestEqual(TEXT("378 weapons"), DB.weapon_count(), 378);
	TestEqual(TEXT("234 skills"), DB.skill_count(), 234);
	TestNotNull(TEXT("Sol Badguy registered"), DB.find_class("sol_badguy"));
	TestNotNull(TEXT("Warrior registered"), DB.find_class("warrior"));
	TestNotNull(TEXT("Fire spell registered"), DB.find_skill("spell_fire"));
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FHD2DCombatAutomation, "HD2DTactical.Core.Combat",
	EAutomationTestFlags::EditorContext | EAutomationTestFlags::EngineFilter)

bool FHD2DCombatAutomation::RunTest(const FString& Parameters)
{
	hd2d::D5Database DB;
	std::string Error;
	const FString Dir = FSpriteTextureLoader::ResolveDataDirectory();
	if (!DB.load_from_directory(TCHAR_TO_UTF8(*Dir), Error))
	{
		AddError(TEXT("Failed to load D5 database"));
		return false;
	}

	TestEqual(TEXT("Aptitude formula"), hd2d::FTacticalCombatLogic::aptitude_stat(15, 3, 115), 18);

	hd2d::TacticalBattle Battle(DB);
	Battle.reset();
	hd2d::UnitState* Warrior = Battle.spawn("warrior", 1, hd2d::Team::Player, {1, 1});
	hd2d::UnitState* Orc = Battle.spawn("orc", 1, hd2d::Team::Enemy, {1, 2});
	TestNotNull(TEXT("Spawn warrior"), Warrior);
	TestNotNull(TEXT("Spawn orc"), Orc);
	if (Warrior && Orc)
	{
		const hd2d::DamageResult Hit = Battle.try_attack(Warrior->id, Orc->id, 1);
		TestTrue(TEXT("Attack hits"), Hit.hit && Hit.damage > 0);
	}

	hd2d::FTacticalGridLogic Grid;
	TestFalse(TEXT("JM 20 cannot hop 28"), hd2d::FTacticalGridLogic::can_step(0, 28, 20, false));
	TestTrue(TEXT("Flying ignores jump"), hd2d::FTacticalGridLogic::can_step(0, 28, 20, true));
	return true;
}

IMPLEMENT_SIMPLE_AUTOMATION_TEST(FHD2DLiftThrowAutomation, "HD2DTactical.Core.LiftThrow",
	EAutomationTestFlags::EditorContext | EAutomationTestFlags::EngineFilter)

bool FHD2DLiftThrowAutomation::RunTest(const FString& Parameters)
{
	hd2d::D5Database DB;
	std::string Error;
	const FString Dir = FSpriteTextureLoader::ResolveDataDirectory();
	if (!DB.load_from_directory(TCHAR_TO_UTF8(*Dir), Error))
	{
		AddError(TEXT("Failed to load D5 database"));
		return false;
	}
	hd2d::TacticalBattle Battle(DB);
	Battle.reset();
	hd2d::UnitState* Warrior = Battle.spawn("warrior", 1, hd2d::Team::Player, {4, 4});
	hd2d::UnitState* Prinny = Battle.spawn("prinny", 1, hd2d::Team::Enemy, {4, 5});
	TestTrue(TEXT("Lift prinny"), Warrior && Prinny && Battle.try_lift(Warrior->id, Prinny->id));
	const auto Tiles = Battle.throw_tiles_for(Warrior->id);
	TestTrue(TEXT("Throw tiles exist"), !Tiles.empty());
	if (!Tiles.empty() && Prinny)
	{
		const hd2d::SkillResolveResult Thrown = Battle.try_throw(Warrior->id, Tiles.front());
		TestTrue(TEXT("Throw succeeds"), Thrown.ok);
		TestFalse(TEXT("Thrown prinny explodes"), Battle.find_unit(Prinny->id)->alive);
	}
	return true;
}

#endif
