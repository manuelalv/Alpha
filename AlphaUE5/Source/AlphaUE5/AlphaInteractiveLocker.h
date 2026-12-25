#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "InteractableInterface.h"
#include "AlphaInteractiveLocker.generated.h"

class UStaticMeshComponent;
class USoundBase;

/**
 * Casillero metálico interactivo (SM_LockerFrame + SM_LockerDoor):
 * - Puerta pivotada en SOCKET_DoorHinge (-26.0, -25.6, 0.0 cm) que abre a -104° con SFX_locker_open.
 * - Soporta estado oxidado/atascado con tirón visible + audio SFX_door_locked.
 * - Aloja llaves ocultas en SOCKET_HiddenItem (Enfermería #02 -> Key_407, Archivos #02 -> Key_Master_Archives).
 */
UCLASS()
class ALPHAUE5_API AAlphaInteractiveLocker : public AActor, public IInteractableInterface
{
	GENERATED_BODY()

public:
	AAlphaInteractiveLocker();

	virtual void Tick(float DeltaTime) override;

	// IInteractableInterface
	virtual void OnInteract_Implementation(AAlphaPlayerCharacter* Player) override;
	virtual FText GetInteractionPrompt_Implementation() const override;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Locker")
	FText LockerLabel = FText::FromString(TEXT("Casillero"));

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Locker")
	bool bIsJammed = false;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Locker")
	FText JammedMessage = FText::FromString(TEXT("La puerta esta atascada por el oxido. No logras abrir el casillero."));

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Locker")
	FText EmptyMessage = FText::FromString(TEXT("El casillero esta vacio, solo polvo y humedad."));

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Locker")
	float OpenAngleDeg = -104.0f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Locker")
	float OpenSpeedDegPerSec = 195.0f;

	/** ID de llave oculta (Key_407, Key_Master_Archives, Key_Master_Isolation) o NAME_None si está vacío. */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Loot")
	FName HiddenKeyID = NAME_None;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Loot")
	FText HiddenKeyDisplayName;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Loot")
	FText HiddenKeyDescription;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Loot")
	FText HiddenKeySecretNote;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Audio")
	TObjectPtr<USoundBase> LockerOpenSound;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Audio")
	TObjectPtr<USoundBase> LockerJammedSound;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Audio")
	TObjectPtr<USoundBase> KeyPickupSound;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Alpha|Components")
	TObjectPtr<UStaticMeshComponent> LockerFrameMesh;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Alpha|Components")
	TObjectPtr<USceneComponent> DoorPivot;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Alpha|Components")
	TObjectPtr<UStaticMeshComponent> LockerDoorMesh;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Alpha|Components")
	TObjectPtr<UStaticMeshComponent> HiddenItemMesh;

protected:
	virtual void BeginPlay() override;

private:
	void AlignSockets();
	void StartJammedAnimation();

	bool bIsOpen = false;
	bool bItemTaken = false;
	float CurrentYaw = 0.0f;
	float TargetYaw = 0.0f;

	bool bIsRattling = false;
	float RattleElapsed = 0.0f;
	static constexpr float RattleDuration = 0.32f;
};
