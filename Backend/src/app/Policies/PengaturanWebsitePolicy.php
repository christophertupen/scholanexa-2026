<?php

namespace App\Policies;

class PengaturanWebsitePolicy extends BasePolicy
{
    protected array $roles = ['admin', 'akademik'];
}
