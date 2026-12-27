#pragma once

#include "CoreMinimal.h"
#include "D5Types.h"

#include <string>

inline FString HD2DToFString(const std::string& Value)
{
	return FString(UTF8_TO_TCHAR(Value.c_str()));
}

inline std::string HD2DToStd(const FString& Value)
{
	return std::string(TCHAR_TO_UTF8(*Value));
}

inline FIntPoint HD2DToIntPoint(hd2d::GridPos Pos)
{
	return FIntPoint(Pos.x, Pos.y);
}

inline hd2d::GridPos HD2DFromIntPoint(FIntPoint Pos)
{
	return hd2d::GridPos{Pos.X, Pos.Y};
}
