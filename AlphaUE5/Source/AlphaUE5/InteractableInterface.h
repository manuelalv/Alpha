#pragma once

#include "CoreMinimal.h"
#include "UObject/Interface.h"
#include "InteractableInterface.generated.h"

class AAlphaPlayerCharacter;

UINTERFACE(MinimalAPI, Blueprintable)
class UInteractableInterface : public UInterface
{
	GENERATED_BODY()
};

/**
 * Interfaz común para puertas, casilleros, notas y objetos ocultos de Alpha.
 */
class ALPHAUE5_API IInteractableInterface
{
	GENERATED_BODY()

public:
	UFUNCTION(BlueprintNativeEvent, BlueprintCallable, Category = "Alpha|Interaction")
	void OnInteract(AAlphaPlayerCharacter* Player);

	UFUNCTION(BlueprintNativeEvent, BlueprintCallable, Category = "Alpha|Interaction")
	FText GetInteractionPrompt() const;
};
