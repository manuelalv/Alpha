#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "AlphaGameMode.generated.h"

UCLASS()
class ALPHAUE5_API AAlphaGameMode : public AGameModeBase
{
	GENERATED_BODY()

public:
	AAlphaGameMode();

protected:
	virtual void BeginPlay() override;
};
