#pragma once

#include "CoreMinimal.h"
#include "Blueprint/UserWidget.h"
#include "AlphaTouchHUDWidget.generated.h"

class AAlphaPlayerCharacter;
class UButton;
class UTextBlock;
class UBorder;
class UCanvasPanel;

/**
 * HUD táctil en primera persona para Android (orientación horizontal):
 * - Retícula dinámica central + texto de acción (GetInteractionPrompt).
 * - Botones táctiles en esquina inferior derecha: Interactuar, Linterna, Sprint e Inventario/Maletín.
 * - Indicador discreto de Radio 88.7 MHz que vibra/parpadea cerca de ecos del pasado.
 * - Avisos narrativos temporales y contador opcional de FPS.
 */
UCLASS(Blueprintable)
class ALPHAUE5_API UAlphaTouchHUDWidget : public UUserWidget
{
	GENERATED_BODY()

public:
	UFUNCTION(BlueprintCallable, Category = "Alpha|HUD")
	void BindToPlayer(AAlphaPlayerCharacter* InPlayer);

	UFUNCTION(BlueprintCallable, Category = "Alpha|HUD")
	void SetInteractionPrompt(const FText& NewPrompt);

	UFUNCTION(BlueprintCallable, Category = "Alpha|HUD")
	void ShowNarrativeMessage(const FText& Message, float Duration = 3.8f);

	UFUNCTION(BlueprintCallable, Category = "Alpha|HUD")
	void SetFlashlightState(bool bIsOn);

	UFUNCTION(BlueprintCallable, Category = "Alpha|HUD")
	void SetObjectiveText(const FText& ObjectiveText);

	UFUNCTION(BlueprintCallable, Category = "Alpha|HUD")
	void SetRadioAnomalyStrength(float Strength01);

	UFUNCTION(BlueprintCallable, Category = "Alpha|HUD")
	void SetShowFPS(bool bShow);

protected:
	virtual void NativeOnInitialized() override;
	virtual void NativeConstruct() override;
	virtual void NativeTick(const FGeometry& MyGeometry, float InDeltaTime) override;

	// Opcionales si el diseñador los personaliza en WBP_TouchHUD; si son nulos, se construyen por código.
	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UBorder> ReticleDot;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UTextBlock> PromptText;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UTextBlock> NarrativeToastText;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UTextBlock> ObjectiveTextBlock;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UTextBlock> RadioIndicatorText;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UTextBlock> FpsTextBlock;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UButton> BtnInteract;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UButton> BtnFlashlight;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UButton> BtnSprint;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UButton> BtnInventory;

	UPROPERTY(meta = (BindWidgetOptional))
	TObjectPtr<UButton> BtnSettings;

private:
	void EnsureDefaultLayout();
	void WireButtonDelegates();
	UButton* CreateTouchButton(UCanvasPanel* Root, const FString& Name, const FString& Label,
		const FVector2D& AnchorMinMax, const FVector2D& OffsetPos, const FVector2D& BtnSize,
		const FLinearColor& BgColor);

	UFUNCTION()
	void HandleInteractClicked();

	UFUNCTION()
	void HandleFlashlightClicked();

	UFUNCTION()
	void HandleSprintPressed();

	UFUNCTION()
	void HandleSprintReleased();

	UFUNCTION()
	void HandleInventoryClicked();

	UFUNCTION()
	void HandleSettingsClicked();

	UPROPERTY()
	TWeakObjectPtr<AAlphaPlayerCharacter> OwnerPlayer;

	UPROPERTY()
	TObjectPtr<UTextBlock> FlashlightBtnLabel;

	float NarrativeTimer = 0.0f;
	float RadioAnomalyStrength = 0.0f;
	float FpsSmooth = 60.0f;
	bool bShowFpsCounter = true;
	bool bLayoutBuilt = false;
	bool bButtonsWired = false;
};
