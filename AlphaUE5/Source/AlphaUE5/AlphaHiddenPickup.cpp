#include "AlphaHiddenPickup.h"
#include "AlphaInventoryComponent.h"
#include "AlphaPlayerCharacter.h"
#include "Components/BoxComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Kismet/GameplayStatics.h"
#include "Sound/SoundBase.h"
#include "UObject/ConstructorHelpers.h"

AAlphaHiddenPickup::AAlphaHiddenPickup()
{
	PrimaryActorTick.bCanEverTick = false;

	InteractionBounds = CreateDefaultSubobject<UBoxComponent>(TEXT("InteractionBounds"));
	InteractionBounds->InitBoxExtent(FVector(55.0f, 55.0f, 55.0f));
	InteractionBounds->SetCollisionProfileName(TEXT("BlockAllDynamic"));
	InteractionBounds->SetCollisionResponseToChannel(ECC_Visibility, ECR_Block);
	SetRootComponent(InteractionBounds);

	PropMesh = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("PropMesh"));
	PropMesh->SetupAttachment(InteractionBounds);

	static ConstructorHelpers::FObjectFinder<USoundBase> KeySfx(TEXT("/Game/Audio/Mixkit/SFX_key_pickup"));
	if (KeySfx.Succeeded())
	{
		PickupSound = KeySfx.Object;
	}
}

FText AAlphaHiddenPickup::GetInteractionPrompt_Implementation() const
{
	if (bCollected && !GrantedKeyID.IsNone())
	{
		return FText::FromString(TEXT("Ya revisaste este lugar"));
	}
	return InteractionPrompt;
}

void AAlphaHiddenPickup::OnInteract_Implementation(AAlphaPlayerCharacter* Player)
{
	if (!Player)
	{
		return;
	}

	UAlphaInventoryComponent* Inventory = Player->GetInventoryComponent();
	if (!Inventory)
	{
		return;
	}

	if (!GrantedKeyID.IsNone())
	{
		if (bCollected)
		{
			Player->NotifyHudMessage(FText::FromString(TEXT("Solo quedan restos de tela rasgada y polvo.")));
			return;
		}
		bCollected = true;
		if (PickupSound)
		{
			UGameplayStatics::PlaySoundAtLocation(this, PickupSound, GetActorLocation());
		}
		const FText Name = KeyDisplayName.IsEmpty() ? FText::FromName(GrantedKeyID) : KeyDisplayName;
		Inventory->AddKey(GrantedKeyID, Name, KeyDescription, KeySecretNote);
		Player->NotifyHudMessage(FText::Format(FText::FromString(TEXT("Encontraste: {0}")), Name), 4.5f);
	}

	if (!DocumentID.IsNone())
	{
		Inventory->AddDocument(DocumentID, DocumentTitle, DocumentBody);
		Player->NotifyHudMessage(FText::Format(FText::FromString(TEXT("Documento archivado: {0}")), DocumentTitle), 4.2f);
	}
}
