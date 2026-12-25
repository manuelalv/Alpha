#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "InteractableInterface.h"
#include "AlphaInteractiveDoor.generated.h"

class UStaticMeshComponent;
class USoundBase;

/**
 * Puerta hospitalaria interactiva (SM_DoorFrame + SM_DoorLeaf):
 * - Hoja pivotada exactamente en origen local (0,0,0) montada en SOCKET_DoorHinge (-54 cm).
 * - Abre suavemente a 95° con sonido door_creak.
 * - Soporta bloqueo por llave (RequiredKeyID), Reja Norte (2 llaves maestras) y animación de forcejeo.
 */
UCLASS()
class ALPHAUE5_API AAlphaInteractiveDoor : public AActor, public IInteractableInterface
{
	GENERATED_BODY()

public:
	AAlphaInteractiveDoor();

	virtual void Tick(float DeltaTime) override;

	// IInteractableInterface
	virtual void OnInteract_Implementation(AAlphaPlayerCharacter* Player) override;
	virtual FText GetInteractionPrompt_Implementation() const override;

	UFUNCTION(BlueprintCallable, BlueprintPure, Category = "Alpha|Door")
	bool IsDoorOpen() const { return bIsOpen; }

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Door")
	FName DoorID = NAME_None;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Door")
	FText DoorLabel = FText::FromString(TEXT("Puerta"));

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Door")
	bool bIsLocked = false;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Door")
	bool bPermanentlySealed = false;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Door")
	FName RequiredKeyID = NAME_None;

	/** Si es true, requiere ambas llaves maestras (Key_Master_Archives + Key_Master_Isolation) para la Reja Norte. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Door")
	bool bRequiresNorthGateMasterKeys = false;

	/** Activa el estado Otherworld en el inventario/ECG al abrir la sala de Aislamiento. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Door")
	bool bTriggersOtherworldOnOpen = false;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Door")
	FText LockedMessage = FText::FromString(TEXT("El cerrojo esta atascado desde adentro. No logra abrirse."));

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Door")
	float OpenAngleDeg = 95.0f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Door")
	float OpenSpeedDegPerSec = 145.0f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Audio")
	TObjectPtr<USoundBase> DoorCreakSound;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Audio")
	TObjectPtr<USoundBase> DoorLockedSound;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Alpha|Components")
	TObjectPtr<UStaticMeshComponent> DoorFrameMesh;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Alpha|Components")
	TObjectPtr<USceneComponent> DoorPivot;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Alpha|Components")
	TObjectPtr<UStaticMeshComponent> DoorLeafMesh;

protected:
	virtual void BeginPlay() override;

private:
	void AlignPivotToSocket();
	void StartRattleAnimation();

	bool bIsOpen = false;
	float CurrentYaw = 0.0f;
	float TargetYaw = 0.0f;

	bool bIsRattling = false;
	float RattleElapsed = 0.0f;
	static constexpr float RattleDuration = 0.36f;
};
