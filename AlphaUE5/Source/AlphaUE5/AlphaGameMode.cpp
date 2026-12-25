#include "AlphaGameMode.h"
#include "AlphaHUD.h"
#include "AlphaPlayerCharacter.h"
#include "Engine/Engine.h"

AAlphaGameMode::AAlphaGameMode()
{
	DefaultPawnClass = AAlphaPlayerCharacter::StaticClass();
	HUDClass = AAlphaHUD::StaticClass();
}

void AAlphaGameMode::BeginPlay()
{
	Super::BeginPlay();
	// Suprimir mensajes de depuración rojos en pantalla (p. ej. "Reflection captures need to be rebuilt")
	GAreScreenMessagesEnabled = false;
}
