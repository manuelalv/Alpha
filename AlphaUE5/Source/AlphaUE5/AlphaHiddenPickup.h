#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "InteractableInterface.h"
#include "AlphaHiddenPickup.generated.h"

class UStaticMeshComponent;
class UBoxComponent;
class USoundBase;

/**
 * Objeto interactivo de entorno (llave oculta bajo el colchón de la Camilla Ala Este
 * o documentos/notas legibles repartidos por el Pabellón Alpha).
 */
UCLASS()
class ALPHAUE5_API AAlphaHiddenPickup : public AActor, public IInteractableInterface
{
	GENERATED_BODY()

public:
	AAlphaHiddenPickup();

	virtual void OnInteract_Implementation(AAlphaPlayerCharacter* Player) override;
	virtual FText GetInteractionPrompt_Implementation() const override;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Pickup")
	FText InteractionPrompt = FText::FromString(TEXT("Examinar"));

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Pickup")
	FName GrantedKeyID = NAME_None;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Pickup")
	FText KeyDisplayName;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Pickup")
	FText KeyDescription;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Pickup")
	FText KeySecretNote;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Document")
	FName DocumentID = NAME_None;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Document")
	FText DocumentTitle;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Document")
	FText DocumentBody;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Audio")
	TObjectPtr<USoundBase> PickupSound;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Alpha|Components")
	TObjectPtr<UBoxComponent> InteractionBounds;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Alpha|Components")
	TObjectPtr<UStaticMeshComponent> PropMesh;

private:
	bool bCollected = false;
};
