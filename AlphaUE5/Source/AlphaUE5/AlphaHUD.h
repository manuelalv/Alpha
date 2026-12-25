#pragma once

#include "CoreMinimal.h"
#include "GameFramework/HUD.h"
#include "AlphaHUD.generated.h"

class AAlphaPlayerCharacter;
class AAlphaPreviewStage;
class UAlphaMainMenuWidget;
class UAlphaTouchHUDWidget;
class UAlphaInventoryWidget;
class UAlphaInspectModalWidget;

/**
 * Gestor central de interfaz de Alpha en UE5:
 * - Muestra el Menú Principal y Ajustes al iniciar (UAlphaMainMenuWidget).
 * - Administra el HUD táctil en pantalla (UAlphaTouchHUDWidget).
 * - Gestiona pausa/inventario a pantalla completa (ToggleInventoryMenu -> UAlphaInventoryWidget).
 * - Lanza el visor 3D 360° de objetos (OpenInspectModal -> UAlphaInspectModalWidget).
 * - Muestra avisos narrativos (estática 88.7, reloj 03:17, llaves recogidas).
 */
UCLASS()
class ALPHAUE5_API AAlphaHUD : public AHUD
{
	GENERATED_BODY()

public:
	AAlphaHUD();

	UFUNCTION(BlueprintCallable, Category = "Alpha|HUD")
	void OpenMainMenu(bool bOpenSettings = false);

	UFUNCTION(BlueprintCallable, Category = "Alpha|HUD")
	void StartGameFromMainMenu();

	UFUNCTION(BlueprintCallable, Category = "Alpha|HUD")
	void ToggleInventoryMenu();

	UFUNCTION(BlueprintCallable, Category = "Alpha|HUD")
	void OpenInspectModal(FName ItemID);

	UFUNCTION(BlueprintCallable, Category = "Alpha|HUD")
	void CloseInspectModal();

	UFUNCTION(BlueprintCallable, Category = "Alpha|HUD")
	void ShowNarrativeNotice(const FText& Message, float Duration = 4.0f);

	UFUNCTION(BlueprintCallable, BlueprintPure, Category = "Alpha|HUD")
	bool IsInventoryOpen() const { return bInventoryOpen; }

	UFUNCTION(BlueprintCallable, BlueprintPure, Category = "Alpha|HUD")
	bool IsMainMenuOpen() const { return bMainMenuOpen; }

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Alpha|UI")
	TSubclassOf<UAlphaMainMenuWidget> MainMenuWidgetClass;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Alpha|UI")
	TSubclassOf<UAlphaTouchHUDWidget> TouchHUDWidgetClass;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Alpha|UI")
	TSubclassOf<UAlphaInventoryWidget> InventoryWidgetClass;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Alpha|UI")
	TSubclassOf<UAlphaInspectModalWidget> InspectModalWidgetClass;

	UPROPERTY(EditDefaultsOnly, BlueprintReadOnly, Category = "Alpha|UI")
	TSubclassOf<AAlphaPreviewStage> PreviewStageClass;

protected:
	virtual void BeginPlay() override;

private:
	void EnsurePreviewStages();
	void BindPlayerDelegates(AAlphaPlayerCharacter* Player);

	UFUNCTION()
	void HandleMainMenuPlay();

	UFUNCTION()
	void HandlePromptChanged(const FText& NewPrompt);

	UFUNCTION()
	void HandleHudMessage(const FText& Message, float Duration);

	UFUNCTION()
	void HandleFlashlightToggled(bool bIsOn);

	UFUNCTION()
	void HandleKeyCollected(FName KeyID);

	UFUNCTION()
	void HandleNorthGateReady();

	UFUNCTION()
	void HandleResumeFromInventory();

	UFUNCTION()
	void HandleInspectRequested(FName ItemID);

	UFUNCTION()
	void HandleInspectClosed();

	UFUNCTION()
	void HandleFpsVisibilityChanged(bool bShowFps);

	UPROPERTY()
	TObjectPtr<UAlphaMainMenuWidget> MainMenuWidget;

	UPROPERTY()
	TObjectPtr<UAlphaTouchHUDWidget> TouchHUDWidget;

	UPROPERTY()
	TObjectPtr<UAlphaInventoryWidget> InventoryWidget;

	UPROPERTY()
	TObjectPtr<UAlphaInspectModalWidget> InspectModalWidget;

	UPROPERTY()
	TObjectPtr<AAlphaPreviewStage> MateoPreviewStage;

	UPROPERTY()
	TObjectPtr<AAlphaPreviewStage> InspectPreviewStage;

	UPROPERTY()
	TWeakObjectPtr<AAlphaPlayerCharacter> CachedPlayer;

	bool bMainMenuOpen = false;
	bool bHasStartedOnce = false;
	bool bInventoryOpen = false;
	bool bInspectOpen = false;
};
