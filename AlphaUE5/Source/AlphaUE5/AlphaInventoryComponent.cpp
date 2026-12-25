#include "AlphaInventoryComponent.h"

const FName UAlphaInventoryComponent::KeyID_Room407(TEXT("Key_407"));
const FName UAlphaInventoryComponent::KeyID_MasterArchives(TEXT("Key_Master_Archives"));
const FName UAlphaInventoryComponent::KeyID_MasterIsolation(TEXT("Key_Master_Isolation"));

UAlphaInventoryComponent::UAlphaInventoryComponent()
{
	PrimaryComponentTick.bCanEverTick = false;
	GridCells.Init(NAME_None, TotalCells);
}

void UAlphaInventoryComponent::BeginPlay()
{
	Super::BeginPlay();
	InitializeStartingLoadout();
}

void UAlphaInventoryComponent::InitializeStartingLoadout()
{
	if (Items.Num() > 0)
	{
		RebuildOccupancyGrid();
		return;
	}

	FAlphaInventoryItem Flashlight;
	Flashlight.ItemID = TEXT("flashlight");
	Flashlight.DisplayName = FText::FromString(TEXT("Linterna Tactica"));
	Flashlight.Description = FText::FromString(TEXT("Linterna tactica de doble cono sujeta a la chaqueta de Mateo."));
	Flashlight.SecretInspectNote = FText::FromString(TEXT("Grabado desgastado en el mango: 'PROPIEDAD SANATORIO SANTA CLARA'."));
	Flashlight.Category = EAlphaItemCategory::Equipment;
	Flashlight.GridX = 0;
	Flashlight.GridY = 0;
	Flashlight.Width = 2;
	Flashlight.Height = 1;
	Flashlight.IconAssetPath = TEXT("/Game/UI/Inventory/T_UI_r_flashlight");
	Flashlight.InspectMeshPath = TEXT("/Game/Props/Interactive/SM_InspectFlashlight");
	TryAddItem(Flashlight);

	FAlphaInventoryItem Radio;
	Radio.ItemID = TEXT("radio");
	Radio.DisplayName = FText::FromString(TEXT("Radio Portatil 88.7"));
	Radio.Description = FText::FromString(TEXT("Vieja radio transistor acoplada al cinturon. Emite estatica cerca de ecos del pasado."));
	Radio.SecretInspectNote = FText::FromString(TEXT("La tapa trasera esta vacia: NO tiene baterias y aun asi sintoniza 88.7."));
	Radio.Category = EAlphaItemCategory::Equipment;
	Radio.GridX = 2;
	Radio.GridY = 0;
	Radio.Width = 1;
	Radio.Height = 2;
	Radio.IconAssetPath = TEXT("/Game/UI/Inventory/T_UI_r_radio");
	Radio.InspectMeshPath = TEXT("/Game/Props/Interactive/SM_PocketRadio");
	TryAddItem(Radio);

	FAlphaInventoryItem Slip407;
	Slip407.ItemID = TEXT("slip407");
	Slip407.DisplayName = FText::FromString(TEXT("Talon de Ingreso #407"));
	Slip407.Description = FText::FromString(TEXT("Aparecio bajo tu puerta cubierto de ceniza. Giralo al inspeccionarlo para revisar el reverso."));
	Slip407.SecretInspectNote = FText::FromString(TEXT("Sello rojo tenue al reverso: 'LLAVE 407 GUARDADA EN ENFERMERIA'."));
	Slip407.Category = EAlphaItemCategory::Document;
	Slip407.GridX = 3;
	Slip407.GridY = 0;
	Slip407.Width = 1;
	Slip407.Height = 1;
	Slip407.IconAssetPath = TEXT("/Game/UI/Inventory/T_UI_r_slip407");
	Slip407.InspectMeshPath = TEXT("/Game/Props/Interactive/SM_InspectSlip407");
	TryAddItem(Slip407);

	FAlphaInventoryItem BuildingMap;
	BuildingMap.ItemID = TEXT("map");
	BuildingMap.DisplayName = FText::FromString(TEXT("Plano del Pabellon Alpha"));
	BuildingMap.Description = FText::FromString(TEXT("Plano arquitectonico de la Planta 1 con anotaciones a boligrafo rojo."));
	BuildingMap.SecretInspectNote = FText::FromString(TEXT("Muestra las 5 salas reales de la Planta 1, incluida la Habitacion 407 de Clara."));
	BuildingMap.Category = EAlphaItemCategory::Document;
	BuildingMap.GridX = 4;
	BuildingMap.GridY = 0;
	BuildingMap.Width = 1;
	BuildingMap.Height = 1;
	BuildingMap.IconAssetPath = TEXT("/Game/UI/Inventory/T_UI_item_map");
	BuildingMap.InspectMeshPath = TEXT("/Game/Props/Interactive/SM_InspectSlip407");
	TryAddItem(BuildingMap);

	AddDocument(
		TEXT("expediente_407"),
		FText::FromString(TEXT("EXPEDIENTE #407 — CLARA REYES")),
		FText::FromString(TEXT("Sanatorio Santa Clara — Pabellon Alpha, Planta 1.\nHora del incidente: 03:17.\nFrecuencia registrada: 88.7 MHz.\n\nNota al reverso del talon: revisar Enfermeria, Archivos y la Habitacion 407 para reunir las dos Llaves Maestras de la Reja Norte."))
	);
}

void UAlphaInventoryComponent::RebuildOccupancyGrid()
{
	GridCells.Init(NAME_None, TotalCells);
	for (const FAlphaInventoryItem& Item : Items)
	{
		const int32 EffW = Item.GetEffectiveWidth();
		const int32 EffH = Item.GetEffectiveHeight();
		for (int32 Dy = 0; Dy < EffH; ++Dy)
		{
			for (int32 Dx = 0; Dx < EffW; ++Dx)
			{
				const int32 Cx = Item.GridX + Dx;
				const int32 Cy = Item.GridY + Dy;
				if (Cx >= 0 && Cx < GridCols && Cy >= 0 && Cy < GridRows)
				{
					GridCells[CellIndex(Cx, Cy)] = Item.ItemID;
				}
			}
		}
	}
}

bool UAlphaInventoryComponent::CanPlaceItem(int32 X, int32 Y, int32 EffWidth, int32 EffHeight, FName IgnoreItemID) const
{
	if (EffWidth <= 0 || EffHeight <= 0)
	{
		return false;
	}
	if (X < 0 || Y < 0 || (X + EffWidth) > GridCols || (Y + EffHeight) > GridRows)
	{
		return false;
	}

	for (int32 Dy = 0; Dy < EffHeight; ++Dy)
	{
		for (int32 Dx = 0; Dx < EffWidth; ++Dx)
		{
			const FName Occupant = GridCells[CellIndex(X + Dx, Y + Dy)];
			if (!Occupant.IsNone() && Occupant != IgnoreItemID)
			{
				return false;
			}
		}
	}
	return true;
}

bool UAlphaInventoryComponent::FindFirstFreeSlot(int32 Width, int32 Height, int32& OutX, int32& OutY, bool& OutRotated) const
{
	// Primero intenta sin rotar
	for (int32 Y = 0; Y <= GridRows - Height; ++Y)
	{
		for (int32 X = 0; X <= GridCols - Width; ++X)
		{
			if (CanPlaceItem(X, Y, Width, Height))
			{
				OutX = X;
				OutY = Y;
				OutRotated = false;
				return true;
			}
		}
	}

	// Si es rectangular, intenta rotado 90 grados
	if (Width != Height)
	{
		for (int32 Y = 0; Y <= GridRows - Width; ++Y)
		{
			for (int32 X = 0; X <= GridCols - Height; ++X)
			{
				if (CanPlaceItem(X, Y, Height, Width))
				{
					OutX = X;
					OutY = Y;
					OutRotated = true;
					return true;
				}
			}
		}
	}

	return false;
}

bool UAlphaInventoryComponent::TryAddItem(const FAlphaInventoryItem& NewItem)
{
	if (NewItem.ItemID.IsNone())
	{
		return false;
	}

	// Evitar duplicados del mismo ID
	for (const FAlphaInventoryItem& Existing : Items)
	{
		if (Existing.ItemID == NewItem.ItemID)
		{
			return false;
		}
	}

	FAlphaInventoryItem Placed = NewItem;
	const int32 ReqW = Placed.GetEffectiveWidth();
	const int32 ReqH = Placed.GetEffectiveHeight();

	if (!CanPlaceItem(Placed.GridX, Placed.GridY, ReqW, ReqH))
	{
		int32 FreeX = 0;
		int32 FreeY = 0;
		bool bFreeRot = false;
		if (!FindFirstFreeSlot(Placed.Width, Placed.Height, FreeX, FreeY, bFreeRot))
		{
			return false;
		}
		Placed.GridX = FreeX;
		Placed.GridY = FreeY;
		Placed.bRotated90 = bFreeRot;
	}

	Items.Add(Placed);
	RebuildOccupancyGrid();
	OnInventoryUpdated.Broadcast();
	return true;
}

bool UAlphaInventoryComponent::TryMoveItem(FName ItemID, int32 NewX, int32 NewY, bool bNewRotated90)
{
	for (FAlphaInventoryItem& Item : Items)
	{
		if (Item.ItemID == ItemID)
		{
			const int32 EffW = bNewRotated90 ? Item.Height : Item.Width;
			const int32 EffH = bNewRotated90 ? Item.Width : Item.Height;
			if (!CanPlaceItem(NewX, NewY, EffW, EffH, ItemID))
			{
				return false;
			}
			Item.GridX = NewX;
			Item.GridY = NewY;
			Item.bRotated90 = bNewRotated90;
			RebuildOccupancyGrid();
			OnInventoryUpdated.Broadcast();
			return true;
		}
	}
	return false;
}

bool UAlphaInventoryComponent::TryRotateItem(FName ItemID)
{
	for (const FAlphaInventoryItem& Item : Items)
	{
		if (Item.ItemID == ItemID)
		{
			return TryMoveItem(ItemID, Item.GridX, Item.GridY, !Item.bRotated90);
		}
	}
	return false;
}

bool UAlphaInventoryComponent::RemoveItem(FName ItemID)
{
	const int32 Removed = Items.RemoveAll([ItemID](const FAlphaInventoryItem& Item)
	{
		return Item.ItemID == ItemID;
	});
	if (Removed > 0)
	{
		RebuildOccupancyGrid();
		OnInventoryUpdated.Broadcast();
		return true;
	}
	return false;
}

bool UAlphaInventoryComponent::FindItem(FName ItemID, FAlphaInventoryItem& OutItem) const
{
	for (const FAlphaInventoryItem& Item : Items)
	{
		if (Item.ItemID == ItemID)
		{
			OutItem = Item;
			return true;
		}
	}
	return false;
}

bool UAlphaInventoryComponent::AddKey(FName KeyID, const FText& DisplayName, const FText& Description, const FText& SecretNote)
{
	if (KeyID.IsNone() || OwnedKeys.Contains(KeyID))
	{
		return false;
	}

	OwnedKeys.Add(KeyID);

	FAlphaInventoryItem KeyItem;
	KeyItem.ItemID = KeyID;
	KeyItem.DisplayName = DisplayName;
	KeyItem.Description = Description;
	KeyItem.SecretInspectNote = SecretNote;
	KeyItem.Category = EAlphaItemCategory::KeyItem;
	KeyItem.Width = 1;
	KeyItem.Height = 1;
	KeyItem.GridX = 0;
	KeyItem.GridY = 2;
	KeyItem.InspectMeshPath = TEXT("/Game/Props/Interactive/SM_KeyItem");

	if (KeyID == KeyID_Room407)
	{
		KeyItem.IconAssetPath = TEXT("/Game/UI/Inventory/T_UI_r_key_407");
	}
	else if (KeyID == KeyID_MasterArchives)
	{
		KeyItem.IconAssetPath = TEXT("/Game/UI/Inventory/T_UI_r_key_archives");
	}
	else if (KeyID == KeyID_MasterIsolation)
	{
		KeyItem.IconAssetPath = TEXT("/Game/UI/Inventory/T_UI_r_key_isolation");
	}
	else
	{
		KeyItem.IconAssetPath = TEXT("/Game/UI/Inventory/T_UI_r_key_407");
	}

	TryAddItem(KeyItem);
	OnKeyCollected.Broadcast(KeyID);

	if (CanUnlockNorthGate() && !bNorthGateBroadcasted)
	{
		bNorthGateBroadcasted = true;
		OnNorthGateReady.Broadcast();
	}

	return true;
}

int32 UAlphaInventoryComponent::GetMasterKeyCount() const
{
	int32 Count = 0;
	if (OwnedKeys.Contains(KeyID_MasterArchives))
	{
		++Count;
	}
	if (OwnedKeys.Contains(KeyID_MasterIsolation))
	{
		++Count;
	}
	return Count;
}

bool UAlphaInventoryComponent::CanUnlockNorthGate() const
{
	return OwnedKeys.Contains(KeyID_MasterArchives) && OwnedKeys.Contains(KeyID_MasterIsolation);
}

bool UAlphaInventoryComponent::AddDocument(FName DocID, const FText& Title, const FText& BodyText)
{
	if (DocID.IsNone() || HasDocument(DocID))
	{
		return false;
	}

	FAlphaDocumentEntry Entry;
	Entry.DocID = DocID;
	Entry.Title = Title;
	Entry.BodyText = BodyText;
	Documents.Add(Entry);
	OnInventoryUpdated.Broadcast();
	return true;
}

bool UAlphaInventoryComponent::HasDocument(FName DocID) const
{
	for (const FAlphaDocumentEntry& Doc : Documents)
	{
		if (Doc.DocID == DocID)
		{
			return true;
		}
	}
	return false;
}

void UAlphaInventoryComponent::SetOtherworldActive(bool bActive)
{
	if (bOtherworldActive == bActive)
	{
		return;
	}
	bOtherworldActive = bActive;
	if (bOtherworldActive)
	{
		HealthState = EAlphaHealthState::Alert;
		HeartRateBPM = 108.0f;
	}
	else
	{
		HealthState = EAlphaHealthState::Stable;
		HeartRateBPM = 72.0f;
	}
	OnInventoryUpdated.Broadcast();
}

void UAlphaInventoryComponent::SetHealthState(EAlphaHealthState NewState)
{
	HealthState = NewState;
	switch (NewState)
	{
	case EAlphaHealthState::Stable:   HeartRateBPM = 72.0f;  break;
	case EAlphaHealthState::Caution:  HeartRateBPM = 92.0f;  break;
	case EAlphaHealthState::Alert:    HeartRateBPM = 108.0f; break;
	case EAlphaHealthState::Critical: HeartRateBPM = 132.0f; break;
	}
	OnInventoryUpdated.Broadcast();
}

FText UAlphaInventoryComponent::GetCurrentObjective() const
{
	if (CanUnlockNorthGate())
	{
		return FText::FromString(TEXT("Abre la Reja Norte hacia el Patio de Ceniza (2/2 Llaves Maestras)"));
	}
	if (HasKey(KeyID_Room407))
	{
		return FText::FromString(FString::Printf(
			TEXT("Reune las Llaves Maestras en Archivos y Aislamiento (%d/2)"), GetMasterKeyCount()));
	}
	return FText::FromString(TEXT("Explora Enfermeria y Archivos en busca de la Llave 407"));
}
