#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Character.h"
#include "InputActionValue.h"
#include "AlphaPlayerCharacter.generated.h"

class UCameraComponent;
class USpotLightComponent;
class USoundBase;
class UInputMappingContext;
class UInputAction;
class UAlphaInventoryComponent;

DECLARE_DYNAMIC_MULTICAST_DELEGATE_OneParam(FOnAlphaPromptChanged, const FText&, NewPrompt);
DECLARE_DYNAMIC_MULTICAST_DELEGATE_TwoParams(FOnAlphaHudMessage, const FText&, Message, float, Duration);
DECLARE_DYNAMIC_MULTICAST_DELEGATE_OneParam(FOnAlphaInventoryToggled, bool, bInventoryOpen);
DECLARE_DYNAMIC_MULTICAST_DELEGATE_OneParam(FOnAlphaFlashlightToggled, bool, bIsOn);

/**
 * Controlador en primera persona de Mateo Reyes para Android (Vulkan móvil) y Editor:
 * - Movimiento + cámara táctil + sprint con EnhancedInput.
 * - Linterna táctica de doble cono (interno con sombra dinámica móvil + externo suave).
 * - Trazado de interacción LineTraceSingleByChannel con alcance de 220 cm.
 */
UCLASS()
class ALPHAUE5_API AAlphaPlayerCharacter : public ACharacter
{
	GENERATED_BODY()

public:
	AAlphaPlayerCharacter();

	virtual void Tick(float DeltaTime) override;
	virtual void SetupPlayerInputComponent(class UInputComponent* PlayerInputComponent) override;

	UFUNCTION(BlueprintCallable, Category = "Alpha|Flashlight")
	void ToggleFlashlight();

	UFUNCTION(BlueprintCallable, BlueprintPure, Category = "Alpha|Flashlight")
	bool IsFlashlightOn() const { return bIsFlashlightOn; }

	UFUNCTION(BlueprintCallable, Category = "Alpha|Interaction")
	void TryInteract();

	UFUNCTION(BlueprintCallable, Category = "Alpha|UI")
	void ToggleInventory();

	UFUNCTION(BlueprintCallable, Category = "Alpha|Movement")
	void SetSprinting(bool bSprinting);

	UFUNCTION(BlueprintCallable, Category = "Alpha|Flashlight")
	void SetFlashlightShadowsEnabled(bool bEnabled);

	UFUNCTION(BlueprintCallable, BlueprintPure, Category = "Alpha|Audio")
	float ComputeRadioAnomalyStrength() const;

	UFUNCTION(BlueprintCallable, Category = "Alpha|Input")
	void HandleTouchLook(FVector2D Delta);

	UFUNCTION(BlueprintCallable, Category = "Alpha|Input")
	void SetTouchLookSensitivity(float NewSensitivity) { TouchLookSensitivity = FMath::Clamp(NewSensitivity, 0.08f, 1.0f); }

	UFUNCTION(BlueprintCallable, BlueprintPure, Category = "Alpha|Input")
	float GetTouchLookSensitivity() const { return TouchLookSensitivity; }

	UFUNCTION(BlueprintCallable, Category = "Alpha|UI")
	void NotifyHudMessage(const FText& Message, float Duration = 3.8f);

	UFUNCTION(BlueprintCallable, BlueprintPure, Category = "Alpha|Inventory")
	UAlphaInventoryComponent* GetInventoryComponent() const { return InventoryComponent; }

	UFUNCTION(BlueprintCallable, BlueprintPure, Category = "Alpha|Interaction")
	FText GetCurrentInteractionPrompt() const { return CurrentInteractionPrompt; }

	UPROPERTY(BlueprintAssignable, Category = "Alpha|Events")
	FOnAlphaPromptChanged OnInteractionPromptChanged;

	UPROPERTY(BlueprintAssignable, Category = "Alpha|Events")
	FOnAlphaHudMessage OnHudMessage;

	UPROPERTY(BlueprintAssignable, Category = "Alpha|Events")
	FOnAlphaInventoryToggled OnInventoryToggled;

	UPROPERTY(BlueprintAssignable, Category = "Alpha|Events")
	FOnAlphaFlashlightToggled OnFlashlightToggled;

protected:
	virtual void BeginPlay() override;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Alpha|Camera")
	TObjectPtr<UCameraComponent> FirstPersonCamera;

	/** Cono interno focalizado — único SpotLight con sombras dinámicas móviles activas. */
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Alpha|Flashlight")
	TObjectPtr<USpotLightComponent> InnerFlashlightCone;

	/** Cono externo amplio sin sombras para iluminación periférica realista. */
	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Alpha|Flashlight")
	TObjectPtr<USpotLightComponent> OuterFlashlightCone;

	UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category = "Alpha|Inventory")
	TObjectPtr<UAlphaInventoryComponent> InventoryComponent;

	// --- Enhanced Input ---
	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Alpha|Input")
	TObjectPtr<UInputMappingContext> DefaultMappingContext;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Alpha|Input")
	TObjectPtr<UInputAction> MoveAction;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Alpha|Input")
	TObjectPtr<UInputAction> LookAction;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Alpha|Input")
	TObjectPtr<UInputAction> SprintAction;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Alpha|Input")
	TObjectPtr<UInputAction> InteractAction;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Alpha|Input")
	TObjectPtr<UInputAction> FlashlightAction;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Alpha|Input")
	TObjectPtr<UInputAction> InventoryAction;

	// --- Parámetros de movimiento e interacción ---
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Movement")
	float WalkSpeed = 280.0f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Movement")
	float SprintSpeed = 460.0f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Movement")
	float TouchLookSensitivity = 0.25f;

	/** Alcance de interacción en centímetros (220 cm = 2.2 m). */
	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Interaction")
	float InteractionRange = 220.0f;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Audio")
	TObjectPtr<USoundBase> FlashlightClickSound;

private:
	void OnMove(const FInputActionValue& Value);
	void OnLook(const FInputActionValue& Value);
	void OnSprintStarted(const FInputActionValue& Value);
	void OnSprintCompleted(const FInputActionValue& Value);
	void MoveForwardAxis(float AxisValue);
	void MoveRightAxis(float AxisValue);
	void TurnAxis(float AxisValue);
	void LookUpAxis(float AxisValue);
	void OnTouchPressed(ETouchIndex::Type FingerIndex, FVector Location);
	void OnTouchMoved(ETouchIndex::Type FingerIndex, FVector Location);
	void OnTouchReleased(ETouchIndex::Type FingerIndex, FVector Location);
	void UpdateInteractionTrace();
	void ApplyFlashlightVisibility();

	bool bIsFlashlightOn = true;
	bool bInventoryOpen = false;
	bool bTouchLooking = false;
	ETouchIndex::Type LookFingerIndex = ETouchIndex::Touch1;
	FVector2D LastTouchLookPos = FVector2D::ZeroVector;

	UPROPERTY()
	TObjectPtr<AActor> CurrentInteractable;

	FText CurrentInteractionPrompt;
};
