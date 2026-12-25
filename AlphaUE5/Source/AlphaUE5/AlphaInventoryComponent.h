#pragma once

#include "CoreMinimal.h"
#include "Components/ActorComponent.h"
#include "AlphaInventoryComponent.generated.h"

UENUM(BlueprintType)
enum class EAlphaItemCategory : uint8
{
	Equipment  UMETA(DisplayName = "Equipment"),
	KeyItem    UMETA(DisplayName = "Key Item"),
	Document   UMETA(DisplayName = "Document"),
	Consumable UMETA(DisplayName = "Consumable")
};

UENUM(BlueprintType)
enum class EAlphaHealthState : uint8
{
	Stable   UMETA(DisplayName = "Estable"),
	Caution  UMETA(DisplayName = "Precaucion"),
	Alert    UMETA(DisplayName = "Alerta"),
	Critical UMETA(DisplayName = "Critico")
};

USTRUCT(BlueprintType)
struct FAlphaInventoryItem
{
	GENERATED_BODY()

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Inventory")
	FName ItemID = NAME_None;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Inventory")
	FText DisplayName;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Inventory")
	FText Description;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Inventory")
	FText SecretInspectNote;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Inventory")
	EAlphaItemCategory Category = EAlphaItemCategory::Equipment;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Inventory")
	int32 GridX = 0;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Inventory")
	int32 GridY = 0;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Inventory")
	int32 Width = 1;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Inventory")
	int32 Height = 1;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Inventory")
	bool bRotated90 = false;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Inventory")
	FString IconAssetPath;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Inventory")
	FString InspectMeshPath;

	int32 GetEffectiveWidth() const { return bRotated90 ? Height : Width; }
	int32 GetEffectiveHeight() const { return bRotated90 ? Width : Height; }
};

USTRUCT(BlueprintType)
struct FAlphaDocumentEntry
{
	GENERATED_BODY()

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Documents")
	FName DocID = NAME_None;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Documents")
	FText Title;

	UPROPERTY(EditAnywhere, BlueprintReadWrite, Category = "Alpha|Documents")
	FText BodyText;
};

DECLARE_DYNAMIC_MULTICAST_DELEGATE(FOnAlphaInventoryUpdated);
DECLARE_DYNAMIC_MULTICAST_DELEGATE_OneParam(FOnAlphaKeyCollected, FName, KeyID);
DECLARE_DYNAMIC_MULTICAST_DELEGATE(FOnAlphaNorthGateReady);

/**
 * Inventario estilo Resident Evil 4 Remake:
 * - Cuadrícula táctica de 7 x 4 (28 celdas) con soporte de rotación 90°.
 * - Gestión de llaves, documentos (Expediente #407), estado ECG y desbloqueo de Reja Norte.
 */
UCLASS(ClassGroup = (Alpha), meta = (BlueprintSpawnableComponent))
class ALPHAUE5_API UAlphaInventoryComponent : public UActorComponent
{
	GENERATED_BODY()

public:
	UAlphaInventoryComponent();

	static constexpr int32 GridCols = 7;
	static constexpr int32 GridRows = 4;
	static constexpr int32 TotalCells = GridCols * GridRows;

	static const FName KeyID_Room407;
	static const FName KeyID_MasterArchives;
	static const FName KeyID_MasterIsolation;

	// --- Cuadrícula RE4 7x4 ---
	UFUNCTION(BlueprintCallable, Category = "Alpha|Inventory")
	bool CanPlaceItem(int32 X, int32 Y, int32 EffWidth, int32 EffHeight, FName IgnoreItemID = NAME_None) const;

	UFUNCTION(BlueprintCallable, Category = "Alpha|Inventory")
	bool TryAddItem(const FAlphaInventoryItem& NewItem);

	UFUNCTION(BlueprintCallable, Category = "Alpha|Inventory")
	bool TryMoveItem(FName ItemID, int32 NewX, int32 NewY, bool bNewRotated90);

	UFUNCTION(BlueprintCallable, Category = "Alpha|Inventory")
	bool TryRotateItem(FName ItemID);

	UFUNCTION(BlueprintCallable, Category = "Alpha|Inventory")
	bool RemoveItem(FName ItemID);

	UFUNCTION(BlueprintCallable, BlueprintPure, Category = "Alpha|Inventory")
	bool FindItem(FName ItemID, FAlphaInventoryItem& OutItem) const;

	UFUNCTION(BlueprintCallable, BlueprintPure, Category = "Alpha|Inventory")
	const TArray<FAlphaInventoryItem>& GetItems() const { return Items; }

	// --- Llaves y Reja Norte ---
	UFUNCTION(BlueprintCallable, Category = "Alpha|Keys")
	bool AddKey(FName KeyID, const FText& DisplayName, const FText& Description, const FText& SecretNote);

	UFUNCTION(BlueprintCallable, BlueprintPure, Category = "Alpha|Keys")
	bool HasKey(FName KeyID) const { return OwnedKeys.Contains(KeyID); }

	UFUNCTION(BlueprintCallable, BlueprintPure, Category = "Alpha|Keys")
	int32 GetMasterKeyCount() const;

	UFUNCTION(BlueprintCallable, BlueprintPure, Category = "Alpha|Keys")
	bool CanUnlockNorthGate() const;

	// --- Documentos (Expediente #407 y notas) ---
	UFUNCTION(BlueprintCallable, Category = "Alpha|Documents")
	bool AddDocument(FName DocID, const FText& Title, const FText& BodyText);

	UFUNCTION(BlueprintCallable, BlueprintPure, Category = "Alpha|Documents")
	bool HasDocument(FName DocID) const;

	UFUNCTION(BlueprintCallable, BlueprintPure, Category = "Alpha|Documents")
	const TArray<FAlphaDocumentEntry>& GetDocuments() const { return Documents; }

	// --- Estado ECG / Salud ---
	UFUNCTION(BlueprintCallable, Category = "Alpha|ECG")
	void SetOtherworldActive(bool bActive);

	UFUNCTION(BlueprintCallable, Category = "Alpha|ECG")
	void SetHealthState(EAlphaHealthState NewState);

	UFUNCTION(BlueprintCallable, BlueprintPure, Category = "Alpha|ECG")
	EAlphaHealthState GetHealthState() const { return HealthState; }

	UFUNCTION(BlueprintCallable, BlueprintPure, Category = "Alpha|ECG")
	float GetHeartRateBPM() const { return HeartRateBPM; }

	UFUNCTION(BlueprintCallable, BlueprintPure, Category = "Alpha|ECG")
	bool IsOtherworldActive() const { return bOtherworldActive; }

	UFUNCTION(BlueprintCallable, BlueprintPure, Category = "Alpha|Objective")
	FText GetCurrentObjective() const;

	UPROPERTY(BlueprintAssignable, Category = "Alpha|Events")
	FOnAlphaInventoryUpdated OnInventoryUpdated;

	UPROPERTY(BlueprintAssignable, Category = "Alpha|Events")
	FOnAlphaKeyCollected OnKeyCollected;

	UPROPERTY(BlueprintAssignable, Category = "Alpha|Events")
	FOnAlphaNorthGateReady OnNorthGateReady;

protected:
	virtual void BeginPlay() override;

private:
	void InitializeStartingLoadout();
	void RebuildOccupancyGrid();
	bool FindFirstFreeSlot(int32 Width, int32 Height, int32& OutX, int32& OutY, bool& OutRotated) const;
	int32 CellIndex(int32 X, int32 Y) const { return Y * GridCols + X; }

	UPROPERTY(VisibleAnywhere, Category = "Alpha|Inventory")
	TArray<FAlphaInventoryItem> Items;

	UPROPERTY(VisibleAnywhere, Category = "Alpha|Inventory")
	TArray<FName> GridCells;

	UPROPERTY(VisibleAnywhere, Category = "Alpha|Keys")
	TSet<FName> OwnedKeys;

	UPROPERTY(VisibleAnywhere, Category = "Alpha|Documents")
	TArray<FAlphaDocumentEntry> Documents;

	UPROPERTY(VisibleAnywhere, Category = "Alpha|ECG")
	EAlphaHealthState HealthState = EAlphaHealthState::Stable;

	UPROPERTY(VisibleAnywhere, Category = "Alpha|ECG")
	float HeartRateBPM = 72.0f;

	UPROPERTY(VisibleAnywhere, Category = "Alpha|ECG")
	bool bOtherworldActive = false;

	bool bNorthGateBroadcasted = false;
};
