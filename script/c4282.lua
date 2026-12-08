-- WX26-P1-008 緑菜結界
-- 以下の２つから１つを選ぶ。
-- ①対戦相手のルリグかシグニ１体を対象とし、このターン、次にそれがアタックしたとき、そのアタックを無効にする。
-- ②あなたのトラッシュにあるすべてのカードをデッキに加えてシャッフルする。【エナチャージ２】をする。
-- 《リコレクトアイコン》［４枚以上］追加でターン終了時まで、あなたは「【常】：あなたがシグニによってダメージを受ける場合、代わりに《無》を支払ってもよい。そうした場合、この能力を失う。」を得る。
local s,id=GetID()
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_ACTIVATE)
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    local m=Duel.SelectOption(tp,aux.Stringid(id,0),aux.Stringid(id,1))
    e:SetLabel(m)
    if m==0 then
      Duel.SelectTarget(tp,function(x) return x:IsType(TYPE_LRIG) or x:IsSigni() end,tp,0,LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SZONE,1,1,nil)
    end
  end)
  e1:SetOperation(function(e,tp)
    if e:GetLabel()==0 then
      local tc=Duel.GetFirstTarget()
      if tc and tc:IsLocation(LOCATION_LRIG+LOCATION_ASSIST+LOCATION_SZONE) then
        -- [まで] 次にアタックしたとき無効にする
        local e0=Effect.CreateEffect(e:GetHandler())
        e0:SetType(EFFECT_TYPE_SINGLE)
        e0:SetCode(EFFECT_NEGATE_NEXT_ATTACK)
        e0:SetReset(RESET_PHASE+PHASE_END)
        tc:RegisterEffect(e0)
      end
    else
      local tg=Duel.GetMatchingGroup(nil,tp,LOCATION_TRASH,0,nil)
      Duel.SendToDeckShuffle(tg,tp)
      Duel.EnaCharge(tp,2)
    end
    if Duel.GetMatchingGroup(function(x) return x:IsType(TYPE_ARTS) end,tp,LOCATION_LTRASH,0,nil):GetCount()>=4 then
      -- [の間] ターン終了時までシグニダメージ代替能力を得る（使ったら失う）
      local e0=Effect.CreateEffect(e:GetHandler())
      e0:SetType(EFFECT_TYPE_FIELD)
      e0:SetCode(EFFECT_DAMAGE_SUBSTITUTE)
      e0:SetTargetRange(1,0)
      e0:SetTarget(function(e2,x) return x:IsSigni() end)
      e0:SetCost(function(e2,tp2,eg,ep,ev,re,r,rp,chk)
        if chk==0 then return Duel.CanPayEna(tp2,"{C}") end
        if Duel.PayEna(tp2,"{C}") then Duel.LoseAbility(e2,RESET_PHASE+PHASE_END) end
      end)
      e0:SetReset(RESET_PHASE+PHASE_END)
      Duel.RegisterEffect(e0,tp)
    end
  end)
  c:RegisterEffect(e1)
end
