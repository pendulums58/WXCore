-- WXEX2-09 誓約の記憶　リル
-- 【常】：アタックフェイズの間、自身の下にカードが３枚以上ある《ライズアイコン》を持つあなたのシグニが対戦相手の効果によって場を離れる場合、代わりにその下からすべてのカードをトラッシュに置いてもよい。
-- 【起】《ターン１回》《アタックフェイズアイコン》《赤×0》：あなたのトラッシュから《ライズアイコン》を持つシグニ１枚を対象とし、それを場に出す。
-- 【起】《ゲーム１回》オーネスト《コインアイコン》：対戦相手はカード名１つを宣言する。このターン、対戦相手は宣言したカード名以外のアーツを使用できない。
local s,id=GetID()
-- 「代わりにその下からすべてのカードをトラッシュに置いてもよい」
aux.LEAVE_GUARD_OPS[id]=function(ge,c) Duel.SendToTrash(c:GetUnderGroup(),REASON_EFFECT) end
function s.initial_effect(c)
  -- [の間] 【常】 상대 효과만(룰 처리의 파워 0 바니시는 아니다. FAQ 2). 아래 카드는 ライズ·「下に置く」로 놓인 것(FAQ 1)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_FIELD)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EFFECT_LEAVE_GUARD)
  e1:SetRange(LOCATION_LRIG)
  e1:SetTargetRange(LOCATION_SZONE,0)
  e1:SetTarget(function(e,x) return x:IsSigni() and x:HasRiseIcon() and x:GetUnderGroup():GetCount()>=3 end)
  e1:SetCondition(function() return Duel.GetPhase()==PHASE_ATTACK end)
  e1:SetValue(0)
  c:RegisterEffect(e1)
  -- 라이즈 조건은 채워야 한다(FAQ 3)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_IGNITION)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetRange(LOCATION_LRIG)
  e2:SetTiming(TIMING_ATTACK)
  e2:SetCountLimit(1)
  e2:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,function(x) return x:IsSigni() and x:HasRiseIcon() end,tp,LOCATION_TRASH,0,1,1,nil)
  end)
  e2:SetOperation(function(e,tp)
    local tc=Duel.GetFirstTarget()
    if tc and tc:IsRelateToEffect(e) then Duel.PutOnField(tc,tp) end
  end)
  c:RegisterEffect(e2)
  local e3=Effect.CreateEffect(c)
  e3:SetType(EFFECT_TYPE_IGNITION)
  e3:SetDescription(aux.Ability(id,2))
  e3:SetProperty(EFFECT_FLAG_COIN_TECH)  -- コイン技「オーネスト」
  e3:SetRange(LOCATION_LRIG)
  e3:SetCountLimit(1,true)
  e3:SetCoinCost(1)
  e3:SetOperation(function(e,tp)
    local cid=Duel.AnnounceCard(1-tp)
    -- [まで] このターン
    local e1=Effect.CreateEffect(e:GetHandler())
    e1:SetType(EFFECT_TYPE_FIELD)
    e1:SetCode(EFFECT_CANNOT_USE)
    e1:SetTargetRange(0,1)
    e1:SetTarget(function(ef,x) return x:IsType(TYPE_ARTS) and not x:IsCardName(cid) end)
    e1:SetReset(RESET_PHASE+PHASE_END)
    Duel.RegisterEffect(e1,tp)
  end)
  c:RegisterEffect(e3)
end
