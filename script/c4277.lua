-- WX26-P1-003 熱突猛進
-- ベット―《コインアイコン》《コインアイコン》《コインアイコン》 / あなたがベットしていた場合、このアーツの使用コストは《無×1》減る。
-- 以下の３つから２つまで選ぶ。
-- ①あなたのシグニ１体を対象とし、ターン終了時まで、それは【ダブルクラッシュ】を得る。
-- ②このターン、次にあなたのルリグがアタックしたとき、そのアタックの間、対戦相手は【ガード】ができない。
-- ③対戦相手のセンタールリグがレベル３以上の場合、対戦相手は自分のエナゾーンからカード３枚を選びトラッシュに置く。（２枚以下の場合、それらをすべて選ぶ）
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local ms=Duel.SelectModes(tp,0,2,aux.Stringid(id,0),aux.Stringid(id,1),aux.Stringid(id,2))
    local mask=0
    for _,m in ipairs(ms) do
      mask=mask|(1<<m)
      if m==0 then Duel.SelectTarget(tp,function(x) return x:IsSigni() end,tp,LOCATION_SZONE,0,1,1,nil) end
    end
    e:SetLabel(mask)
  end)
  e1:SetBet(3)
  e1:SetBetCost("{R}")
  e1:SetOperation(function(e,tp)
    local mask=e:GetLabel()
    if (mask&1)~=0 then
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsLocation(LOCATION_SZONE) then aux.GrantKeyword(e,tc,EFFECT_DOUBLE_CRUSH) end
    end
    if (mask&2)~=0 then
      local t=Effect.CreateEffect(e:GetHandler())
      t:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
      t:SetCode(EVENT_ATTACK)
      t:SetCondition(function(e2,tp2,eg) local x=eg:GetFirst() return x:GetControler()==tp2 and x:IsType(TYPE_LRIG) end)
      t:SetOperation(function(e2,tp2)
        -- [の間] そのアタックの間【ガード】できない
        local ng=Effect.CreateEffect(e2:GetHandler())
        ng:SetType(EFFECT_TYPE_FIELD)
        ng:SetCode(EFFECT_CANNOT_GUARD)
        ng:SetTargetRange(0,1)
        ng:SetReset(RESET_ATTACK)
        Duel.RegisterEffect(ng,tp2)
        Duel.LoseAbility(e2,RESET_PHASE+PHASE_END)
      end)
      t:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(t,tp)
    end
    if (mask&4)~=0 then
      local cl=Duel.GetMatchingGroup(nil,tp,0,LOCATION_LRIG,nil):GetFirst()
      if cl and cl:GetLevel()>=3 then
        local eg=Duel.GetMatchingGroup(nil,1-tp,LOCATION_ENA,0,nil)
        local n=math.min(3,eg:GetCount())
        if n>0 then
          local sg=Duel.SelectCards(1-tp,eg,n,n)
          Duel.SendToTrash(sg,REASON_EFFECT)
        end
      end
    end
  end)
  c:RegisterEffect(e1)
end
